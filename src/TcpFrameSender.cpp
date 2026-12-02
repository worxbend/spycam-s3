#include "TcpFrameSender.h"

#include <FrameProtocol.h>

#include "AppConfig.h"
#include "SerialLog.h"

#include <errno.h>
#include <lwip/sockets.h>

namespace {
constexpr size_t kSendChunkSize = 4096;
}

TcpFrameSender::TcpFrameSender(const char *host, uint16_t port)
    : host_(host),
      port_(port),
      sequence_(0),
      backoff_(app_config::RECONNECT_BACKOFF_MIN_MS, app_config::RECONNECT_BACKOFF_MAX_MS),
      sentFrames_(0),
      failedSends_(0),
      statusLog_(app_config::STATUS_LOG_INTERVAL_MS, 0)
{
}

void TcpFrameSender::begin()
{
  serial_log::info("Initializing WiFi/TCP sender");
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  WiFi.persistent(false);
  statusLog_ = timing::IntervalTimer(app_config::STATUS_LOG_INTERVAL_MS, millis());
}

bool TcpFrameSender::ensureConnected()
{
  if (!ensureWifiConnected()) {
    return false;
  }
  return ensureTcpConnected();
}

bool TcpFrameSender::sendFrame(const CameraFrame &frame)
{
  const uint8_t *payload = frame.data();
  const size_t payloadLen = frame.size();
  if (payload == nullptr || payloadLen == 0) {
    return false;
  }

  // The caller owns connection management (senderTask calls ensureConnected()
  // before it takes a frame), so a frame is never held across a reconnect.
  if (!client_.connected()) {
    return false;
  }

  const uint32_t frameSequence = sequence_++;

  uint8_t header[frame_protocol::HEADER_SIZE];
  frame_protocol::buildHeader(header, frameSequence, static_cast<uint32_t>(payloadLen), millis());

  uint8_t cameraId[frame_protocol::CAMERA_ID_SIZE];
  frame_protocol::buildCameraId(cameraId, app_config::CAMERA_ID);

  // One clock for every write in this frame. A fresh SEND_TIMEOUT_MS per
  // write would let a stalled peer hold the CameraFrame for three deadlines.
  const uint32_t startedAt = millis();
  const bool sent = sendAll(header, sizeof(header), startedAt) &&
                    sendAll(cameraId, sizeof(cameraId), startedAt) &&
                    sendAll(payload, payloadLen, startedAt);
  const uint32_t elapsed = millis() - startedAt;

  if (!sent) {
    ++failedSends_;
    serial_log::warn("TCP send failed; connection will be reopened");
    disconnect();
    return false;
  }

  ++sentFrames_;
  resetBackoff();
  serial_log::debug("Sent frame camera=%lu seq=%lu bytes=%u elapsed=%lums",
                    static_cast<unsigned long>(app_config::CAMERA_ID),
                    static_cast<unsigned long>(frameSequence),
                    static_cast<unsigned>(payloadLen),
                    static_cast<unsigned long>(elapsed));

  if (statusLog_.due(millis())) {
    serial_log::info("Sender task: sent=%lu failed_sends=%lu last_seq=%lu wifi_rssi=%ld stack_free=%u",
                     static_cast<unsigned long>(sentFrames_),
                     static_cast<unsigned long>(failedSends_),
                     static_cast<unsigned long>(frameSequence),
                     static_cast<long>(WiFi.RSSI()),
                     static_cast<unsigned>(uxTaskGetStackHighWaterMark(nullptr)));
  }

  if (elapsed > app_config::FRAME_INTERVAL_MS) {
    serial_log::warn("Sender is slower than capture interval (%lums > %lums); stale frames will be dropped",
                     static_cast<unsigned long>(elapsed),
                     static_cast<unsigned long>(app_config::FRAME_INTERVAL_MS));
  }

  return true;
}

void TcpFrameSender::disconnect()
{
  // WiFiClient::connected() already returns false once the peer sends a FIN,
  // but the socket stays open until stop() releases it, so stop unconditionally.
  client_.stop();
}

bool TcpFrameSender::ensureWifiConnected()
{
  if (WiFi.status() == WL_CONNECTED) {
    return true;
  }

  disconnect();
  serial_log::info("Connecting WiFi");
  WiFi.disconnect(false);
  WiFi.begin(app_config::WIFI_SSID, app_config::WIFI_PASSWORD);

  const uint32_t startedAt = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - startedAt < app_config::WIFI_CONNECT_TIMEOUT_MS) {
    vTaskDelay(pdMS_TO_TICKS(250));
  }

  if (WiFi.status() != WL_CONNECTED) {
    serial_log::warn("WiFi connect timed out");
    waitBackoff();
    return false;
  }

  serial_log::info("WiFi connected: ip=%s mac=%s rssi=%ld",
                   WiFi.localIP().toString().c_str(),
                   WiFi.macAddress().c_str(),
                   static_cast<long>(WiFi.RSSI()));
  resetBackoff();
  return true;
}

bool TcpFrameSender::ensureTcpConnected()
{
  if (client_.connected()) {
    return true;
  }

  client_.stop();
  serial_log::info("Connecting TCP %s:%u", host_, static_cast<unsigned>(port_));
  const bool connected = client_.connect(host_, port_, app_config::TCP_CONNECT_TIMEOUT_MS);
  if (!connected) {
    serial_log::warn("TCP connect failed");
    waitBackoff();
    return false;
  }

  // setsockopt needs the descriptor connect() just created. A failed option
  // must not drop the link: sendAll still stops on SEND_TIMEOUT_MS.
  client_.setNoDelay(true);
  client_.setTimeout(app_config::SEND_TIMEOUT_MS / 1000);

  serial_log::info("TCP connected");
  resetBackoff();
  return true;
}

bool TcpFrameSender::sendAll(const uint8_t *data, size_t len, uint32_t startedAt)
{
  size_t sent = 0;

  while (sent < len) {
    if (!client_.connected()) {
      return false;
    }

    if (millis() - startedAt > app_config::SEND_TIMEOUT_MS) {
      serial_log::warn("TCP send timed out");
      return false;
    }

    const size_t remaining = len - sent;
    const size_t chunkLen = remaining > kSendChunkSize ? kSendChunkSize : remaining;
    // WiFiClient::write resets its retry count on every accepted byte, so a
    // peer that keeps reading can hold that call, and this frame, past the
    // deadline above. One non-blocking send returns to that test.
    const ssize_t written = send(client_.fd(), data + sent, chunkLen, MSG_DONTWAIT);
    if (written > 0) {
      sent += static_cast<size_t>(written);
      continue;
    }

    const int sendError = errno;
    if (written < 0 && sendError != EAGAIN && sendError != EWOULDBLOCK) {
      return false;
    }

    vTaskDelay(pdMS_TO_TICKS(5));
  }

  return true;
}

void TcpFrameSender::waitBackoff()
{
  const uint32_t delayMs = backoff_.nextDelayMs();
  serial_log::info("Reconnect backoff %lums", static_cast<unsigned long>(delayMs));
  vTaskDelay(pdMS_TO_TICKS(delayMs));
}

void TcpFrameSender::resetBackoff()
{
  backoff_.reset();
}
