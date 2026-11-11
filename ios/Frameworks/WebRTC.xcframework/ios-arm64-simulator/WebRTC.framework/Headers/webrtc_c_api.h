/*
 * WebRTC C99 API Wrapper
 *
 * This file defines a C99-compatible API for WebRTC PeerConnection and Signal interfaces.
 * This API is compiled into libjingle_peerconnection.so and exported for dynamic loading.
 */

#ifndef API_WEBRTC_C_API_H_
#define API_WEBRTC_C_API_H_

#include <stddef.h>
#include <stdint.h>

/*
 * Export symbols for dynamic loading
 */

#if defined(WEBRTC_WIN) || defined(_WIN32)
#define WEBRTC_C_API __declspec(dllexport)
#else
#define WEBRTC_C_API __attribute__((visibility("default")))
#endif


#ifdef __cplusplus
extern "C" {
#endif




/* ============================================================================
 * Opaque Types - Internal C++ objects wrapped as void*
 * ============================================================================ */

typedef void* webrtc_peer_connection_factory_t;
typedef void* webrtc_peer_connection_t;
typedef void* webrtc_data_channel_t;
typedef void* webrtc_session_t;        /* signal session_object */
typedef void* webrtc_signal_object_t;  /* signal signal_object */
typedef void* webrtc_rtc_thread_t;     /* rtc_thread_t */
typedef void* webrtc_rtc_config_t;     /* RTCConfiguration */
typedef void* webrtc_mutex_t;          /* webrtc::Mutex */

/* ============================================================================
 * Callback Types
 * ============================================================================ */

/* Error codes passed via webrtc_pc_event_cb_t (on_event callback).
 * The C++ implementation calls on_event with these negative codes when
 * the corresponding error condition is detected. */
#define WEBRTC_ERROR_DTLS_MODULE         (-6)    /* DTLS module error (APP disconnect) */
#define WEBRTC_ERROR_DTLS_OOM            (-7)    /* DTLS memory allocation failure */
#define WEBRTC_ERROR_SCTP_STREAM         (-8)    /* usrsctp stream error (APP close) */
#define WEBRTC_ERROR_SOCKET_SEND         (-9)    /* Socket send error (non-retryable) */
#define WEBRTC_ERROR_SCTP_CLOSE          (-10)   /* SCTP stream close (no-DTLS, APP close) */
#define WEBRTC_ERROR_HEARTBEAT_SEND      (-11)   /* P2P heartbeat send failure */
#define WEBRTC_ERROR_NO_DTLS             (-12)   /* Platform has no DTLS but DTLS requested */
#define WEBRTC_ERROR_APP_CLOSE           (-9001) /* App actively closed connection */
#define WEBRTC_ERROR_OOM                 (-9006) /* Memory expansion failure */
#define WEBRTC_ERROR_LITE_NO_WEB         (-9007) /* Lite version, WEB unsupported */
#define WEBRTC_ERROR_HEARTBEAT_TIMEOUT   (-40800)/* P2P heartbeat timeout */

/* PeerConnection event callback */
typedef void (*webrtc_pc_event_cb_t)(void* user_data, int event);

/* PeerConnection new data channel callback */
typedef void (*webrtc_pc_new_channel_cb_t)(void* user_data, webrtc_data_channel_t channel);

/* Data channel message callback */
typedef void (*webrtc_dc_message_cb_t)(void* user_data, const char* buffer, int size);

struct webrtc_channel_vec {
    char* buf;
    int len;
};

struct webrtc_tgtrp_network_quality_observation {
    uint32_t observation_sample_count;
    uint8_t congested;
    uint8_t reserved[3];
    uint32_t loss_rate_ppm;
    uint32_t observed_bitrate_bps;
};

struct webrtc_channel_data_stats {
    uint8_t transport_type;
    uint8_t media_type;
    uint8_t stream_id;
    uint8_t frame_type;
    uint16_t data_channel_id;
    uint8_t peer_state;
    uint8_t has_debug_ping_header;
    uint32_t payload_size;
    uint32_t send_buffer_bytes;
    uint32_t ondata_offset;
    int32_t debug_time_diff_ms;
    uint64_t debug_send_time_ms;
    uint32_t debug_device_ping_ms;
    uint32_t debug_ping_elapsed_ms;
    uint32_t frame_id;
    uint32_t send_ts_span_ms;
    uint32_t first_send_ts_ms;
    uint32_t receive_ms_span;
    uint32_t delivery_since_first_seen_ms;
    uint32_t delivery_rtt_ms;
    uint32_t local_rtt_ms;
    uint32_t peer_rtt_ms;
    uint32_t nack_send_count;
    uint32_t retransmit_segment_count;
    uint16_t sender_pending_wait_ms;
    uint8_t sender_pending_queue_length;
    uint8_t reserved;
    uint16_t pacer_queue_count_max;
    uint16_t pacer_queue_wait_ms_max;
    struct webrtc_tgtrp_network_quality_observation send_quality;
    struct webrtc_tgtrp_network_quality_observation recv_quality;
};

struct webrtc_tgtrp_video_stream_pressure_stats {
    uint32_t struct_size;
    uint8_t stream_id;
    uint8_t in_pressure;
    uint8_t reserved[2];
    uint32_t send_queue_drop_send_buffer_frames;
    uint32_t send_queue_drop_wait_keyframe_frames;
    uint32_t sender_pending_drop_too_old_frames;
    uint32_t sender_pending_current_frames;
    uint32_t sender_pending_peak_frames;
    uint32_t reduce_bitrate_events;
    uint32_t request_keyframe_events;
    uint32_t increase_bitrate_events;
    uint32_t last_event_seq;
    uint8_t last_event_type;
    uint8_t last_event_reason;
    uint8_t last_event_bwe_state;
    uint8_t last_event_bwe_delay_state;
    uint8_t last_event_bwe_app_limited;
    uint8_t reserved2[3];
    uint32_t last_event_target_bitrate_bps;
    uint32_t last_event_receive_bitrate_bps;
    uint32_t last_event_loss_rate_ppm;
};

typedef void (*webrtc_tgtrp_peer_video_stream_pressure_stats_cb_t)(
    void* user_data,
    const struct webrtc_tgtrp_video_stream_pressure_stats* stats);

struct webrtc_tgtrp_video_send_event {
    uint32_t struct_size;
    uint32_t event_seq;
    uint8_t event_type;
    uint8_t reason;
    uint8_t stream_id;
    uint8_t awaiting_keyframe;
    uint32_t rtt_ms;
    uint32_t reduce_threshold_ms;
    uint32_t keyframe_threshold_ms;
    uint32_t pending_head_wait_ms;
    uint32_t backlog_gap_ms;
    uint32_t backlog_span_ms;
    uint32_t pending_frames;
    uint32_t history_frames;
    uint32_t unacked_segments;
    uint32_t dropped_pending_frames;
    uint32_t target_bitrate_bps;
    uint32_t receive_bitrate_bps;
    uint32_t loss_rate_ppm;
    uint8_t bwe_state;
    uint8_t bwe_delay_state;
    uint8_t bwe_app_limited;
    uint8_t reserved_bwe;
};

typedef void (*webrtc_tgtrp_video_send_event_cb_t)(
    void* user_data,
    const struct webrtc_tgtrp_video_send_event* event);

typedef void (*webrtc_dc_message_ex_cb_t)(
    void* user_data,
    uint8_t media_type,
    uint8_t stream_id,
    int frame_type,
    const char* buffer,
    int size,
    const struct webrtc_channel_data_stats* stats);

/* ICE gathering state change callback */
typedef void (*webrtc_gathering_state_cb_t)(void* user_data, int state);

/* ICE connection state change callback */
typedef void (*webrtc_ice_connection_state_cb_t)(void* user_data, int state);

/* Peer connection state change callback */
typedef void (*webrtc_peer_state_cb_t)(void* user_data, int state);

/* Signaling state change callback */
typedef void (*webrtc_signaling_state_cb_t)(void* user_data, int state);

/* Selected candidate pair change callback */
typedef void (*webrtc_selected_pair_cb_t)(void* user_data, const char* local,
                                          const char* remote, int last_recv_ms,
                                          const char* reason);

/* New candidate callback */
typedef void (*webrtc_new_candidate_cb_t)(void* user_data, const char* sdp, int size);

/* Statistics event callback */
typedef void (*webrtc_stat_event_cb_t)(void* user_data, int ev_id, uint16_t ts,
                                       const char* event_payload);

/* CreateOffer/Answer success callback - called when SDP is ready */
typedef void (*webrtc_create_sdp_success_cb_t)(void* user_data, const char* sdp, int is_offer);

/* CreateOffer/Answer failure callback */
typedef void (*webrtc_create_sdp_failure_cb_t)(void* user_data, const char* error);

/* Signal callback - for signal_interface integration */
typedef void (*webrtc_signal_cb_t)(webrtc_session_t session, void* user_data,
                                   const char* eventname, const void* ev_data);

/* ============================================================================
 * Logging Callbacks
 * ============================================================================ */

/* WebRTC log severity levels (matching rtc::LoggingSeverity) */
typedef enum {
    WEBRTC_LOG_VERBOSE = 0,  /* LS_VERBOSE - Detailed debug information */
    WEBRTC_LOG_INFO    = 1,  /* LS_INFO - General information */
    WEBRTC_LOG_WARNING = 2,  /* LS_WARNING - Warning messages */
    WEBRTC_LOG_ERROR   = 3,  /* LS_ERROR - Error messages */
    WEBRTC_LOG_NONE    = 4   /* Disable all logs */
} webrtc_log_level_t;

/* WebRTC log callback - receives formatted log messages from WebRTC internals
 * @param message Formatted log message string
 * @param level Log severity level
 */
typedef void (*webrtc_log_callback_t)(const char* message, webrtc_log_level_t level);

/* Per-PeerConnection timer callback - fires every 1000ms on signaling thread */
typedef void (*webrtc_pc_timer_cb_t)(void* user_data);

/* ============================================================================
 * Structures
 * ============================================================================ */

/* PeerConnection callbacks structure */
struct webrtc_pc_callbacks {
    webrtc_pc_event_cb_t on_event;
    webrtc_pc_new_channel_cb_t on_new_channel;
    webrtc_gathering_state_cb_t on_gathering_state;
    webrtc_ice_connection_state_cb_t on_ice_state;
    webrtc_peer_state_cb_t on_peer_state;
    webrtc_signaling_state_cb_t on_signaling_state;
    webrtc_selected_pair_cb_t on_selected_pair;
    webrtc_new_candidate_cb_t on_new_candidate;
    webrtc_stat_event_cb_t on_stat_event;
    webrtc_pc_timer_cb_t on_timer;  /* fires every 1000ms on signaling thread; NULL to disable */
    void* user_data;
};

/* Data channel callbacks structure */
struct webrtc_dc_callbacks {
    webrtc_dc_message_cb_t on_message;
    void* user_data;
};

/* Connection info structure */
struct webrtc_connection_info {
    char link_mode[64];
    char local_candidate[128];
    char remote_candidate[128];
    char app_internal_ip[64];
    char device_internal_ip[64];
};

/* Signal event data - simplified version matching signal_call_back_event_data */
struct webrtc_signal_event_data {
    const char* remote_deviceid;
    const char* callid;
    const void* payload;
    int payload_size;
};

/* ============================================================================
 * WebRTC Core Functions
 * ============================================================================ */

/**
 * Initialize WebRTC system
 * @param max_send_buffer_size Maximum send buffer size in bytes
 * @return 0 on success, -1 on failure
 */
/**
 * Returns the current monotonic time in milliseconds (cross-platform).
 * Wraps rtc::TimeMillis().
 */
WEBRTC_C_API int64_t webrtc_time_ms(void);

WEBRTC_C_API webrtc_mutex_t webrtc_create_mutex(void);
WEBRTC_C_API void webrtc_destroy_mutex(webrtc_mutex_t mutex);
WEBRTC_C_API void webrtc_mutex_lock(webrtc_mutex_t mutex);
WEBRTC_C_API void webrtc_mutex_unlock(webrtc_mutex_t mutex);

WEBRTC_C_API int webrtc_init(uint32_t max_send_buffer_size);

/**
 * Uninitialize WebRTC system
 */
WEBRTC_C_API void webrtc_uninit(void);

/* ============================================================================
 * PeerConnectionFactory Functions
 * ============================================================================ */

/**
 * Create PeerConnectionFactory
 * @return Factory handle or NULL on failure
 */
WEBRTC_C_API webrtc_peer_connection_factory_t webrtc_create_pc_factory(void);

/**
 * Destroy PeerConnectionFactory
 * @param factory Factory handle
 */
WEBRTC_C_API void webrtc_destroy_pc_factory(webrtc_peer_connection_factory_t factory);

/* ============================================================================
 * PeerConnection Functions
 * ============================================================================ */

/**
 * Create PeerConnection
 * @param factory Factory handle
 * @param callbacks Callback structure
 * @param thread RTC thread (can be NULL for default)
 * @return PeerConnection handle or NULL on failure
 */
WEBRTC_C_API webrtc_peer_connection_t webrtc_create_peer_connection(
    webrtc_peer_connection_factory_t factory,
    const struct webrtc_pc_callbacks* callbacks,
    webrtc_rtc_thread_t thread);

/**
 * Destroy PeerConnection
 * @param pc PeerConnection handle
 */
WEBRTC_C_API void webrtc_destroy_peer_connection(webrtc_peer_connection_t pc);

/**
 * Stop the per-connection 1s timer started during webrtc_create_peer_connection.
 * Call this when the connection has successfully established to avoid spurious timeouts.
 */
WEBRTC_C_API void webrtc_pc_stop_timer(webrtc_peer_connection_t pc);

/**
 * Set local SDP (offer or answer)
 * @param pc PeerConnection handle
 * @param sdp SDP string
 * @param type SDP type (0=offer, 1=pranswer, 2=answer)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_set_local_sdp(webrtc_peer_connection_t pc,
                                      const char* sdp, int type);

/**
 * Set remote SDP (offer or answer)
 * @param pc PeerConnection handle
 * @param sdp SDP string
 * @param type SDP type (0=offer, 1=pranswer, 2=answer)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_set_remote_sdp(webrtc_peer_connection_t pc,
                                       const char* sdp, int type);

/**
 * Get local SDP
 * @param pc PeerConnection handle
 * @param buffer Output buffer for SDP
 * @param buffer_size Buffer size
 * @return Length of SDP string, or -1 on failure
 */
WEBRTC_C_API int webrtc_get_local_sdp(webrtc_peer_connection_t pc,
                                      char* buffer, int buffer_size);

/**
 * Create offer
 * @param pc PeerConnection handle
 * @param on_success Success callback (called when SDP is ready)
 * @param on_failure Failure callback (called on error)
 * @param user_data User data passed to callbacks
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_create_offer(webrtc_peer_connection_t pc,
                                     webrtc_create_sdp_success_cb_t on_success,
                                     webrtc_create_sdp_failure_cb_t on_failure,
                                     void* user_data);

/**
 * Create answer
 * @param pc PeerConnection handle
 * @param on_success Success callback (called when SDP is ready)
 * @param on_failure Failure callback (called on error)
 * @param user_data User data passed to callbacks
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_create_answer(webrtc_peer_connection_t pc,
                                      webrtc_create_sdp_success_cb_t on_success,
                                      webrtc_create_sdp_failure_cb_t on_failure,
                                      void* user_data);

/**
 * Add ICE candidate
 * @param pc PeerConnection handle
 * @param candidate Candidate SDP string
 * @param sdp_mid SDP media ID
 * @param sdp_mline_index SDP media line index
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_add_ice_candidate(webrtc_peer_connection_t pc,
                                          const char* candidate,
                                          const char* sdp_mid,
                                          int sdp_mline_index);

/**
 * Get connection information
 * @param pc PeerConnection handle
 * @param info Output connection info structure
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_get_connection_info(webrtc_peer_connection_t pc,
                                            struct webrtc_connection_info* info);

/**
 * Get actual data transport information.
 * @param pc PeerConnection handle
 * @param buffer Output string buffer
 * @param buffer_size Output buffer size
 * @return Full string length on success, -1 on failure
 */
WEBRTC_C_API int webrtc_get_transport_info(webrtc_peer_connection_t pc,
                                           char* buffer,
                                           int buffer_size);

WEBRTC_C_API void webrtc_set_on_peer_video_stream_pressure_stats(
    webrtc_peer_connection_t pc,
    webrtc_tgtrp_peer_video_stream_pressure_stats_cb_t callback,
    void* user_data);

/**
 * Get statistics
 * @param pc PeerConnection handle
 * @param json_buffer Output buffer for JSON statistics
 * @param buffer_size Buffer size
 * @return Length of JSON string, or -1 on failure
 */
WEBRTC_C_API int webrtc_get_stats(webrtc_peer_connection_t pc,
                                  char* json_buffer, int buffer_size);

/**
 * Set server extended data for peer connection
 * This allows external callers to configure server-provided parameters
 * such as KCP settings, encryption, DTLS flags, etc.
 * @param pc PeerConnection handle
 * @param server_ext_data Pointer to signal_server_notify_ext_data structure
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_set_server_ext_data(webrtc_peer_connection_t pc,
                                             const void* server_ext_data,
                                             uint8_t from_signal_server);

/**
 * Get RTCConfiguration from PeerConnection
 * Returns a pointer to the internal configuration object (not a copy)
 * @param pc PeerConnection handle
 * @return Configuration handle (void*) or NULL on failure
 * @note The returned pointer is valid as long as the PeerConnection exists
 */
WEBRTC_C_API webrtc_rtc_config_t webrtc_get_configuration(webrtc_peer_connection_t pc);

/**
 * Set RTCConfiguration for PeerConnection
 * @param pc PeerConnection handle
 * @param config Configuration handle (obtained from webrtc_get_configuration)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_set_configuration(webrtc_peer_connection_t pc,
                                           webrtc_rtc_config_t config);

/* ============================================================================
 * RTCConfiguration Manipulation Functions
 * ============================================================================ */

/**
 * Add ICE server to configuration
 * @param config Configuration handle (from webrtc_get_configuration)
 * @param urls ICE server URLs (STUN/TURN), comma-separated if multiple
 * @param username Username for TURN server (can be NULL for STUN)
 * @param password Password for TURN server (can be NULL for STUN)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_config_add_ice_server(webrtc_rtc_config_t config,
                                               const char* urls,
                                               const char* username,
                                               const char* password);

/**
 * Set TCP candidate policy for configuration
 * @param config Configuration handle (from webrtc_get_configuration)
 * @param policy 0=Enabled, 1=Disabled
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_config_set_tcp_candidate_policy(webrtc_rtc_config_t config,
                                                         int policy);

/* ============================================================================
 * DataChannel Functions
 * ============================================================================ */

/**
 * Create data channel (async). The channel handle is delivered via the
 * on_new_channel callback registered with webrtc_set_callbacks() when the
 * channel reaches kOpen state.
 * @param pc PeerConnection handle
 * @param label Channel label
 */
WEBRTC_C_API void webrtc_create_data_channel(
    webrtc_peer_connection_t pc,
    const char* label);

/**
 * Send data on channel
 * @param channel Data channel handle
 * @param data Data buffer
 * @param size Data size
 * @return Bytes sent, or -1 on failure
 */
WEBRTC_C_API int webrtc_dc_send(webrtc_data_channel_t channel,
                                const char* data, int size);

WEBRTC_C_API int webrtc_dc_sendv(webrtc_data_channel_t channel,
                                 const struct webrtc_channel_vec* vec,
                                 int vec_cnt);

WEBRTC_C_API int webrtc_dc_video_sndv(webrtc_data_channel_t channel,
                                      uint8_t stream_id,
                                      int frame_type,
                                      const struct webrtc_channel_vec* vec,
                                      int vec_cnt);

WEBRTC_C_API int webrtc_dc_audio_sndv(webrtc_data_channel_t channel,
                                      uint8_t stream_id,
                                      const struct webrtc_channel_vec* vec,
                                      int vec_cnt);

WEBRTC_C_API int webrtc_dc_data_sndv(webrtc_data_channel_t channel,
                                     uint8_t stream_id,
                                     const struct webrtc_channel_vec* vec,
                                     int vec_cnt);

WEBRTC_C_API int webrtc_dc_set_video_send_event_callback(
    webrtc_peer_connection_t pc,
    webrtc_data_channel_t channel,
    uint8_t stream_id,
    webrtc_tgtrp_video_send_event_cb_t callback,
    void* user_data);

WEBRTC_C_API int webrtc_dc_set_video_bitrate_config(
    webrtc_peer_connection_t pc,
    webrtc_data_channel_t channel,
    uint8_t stream_id,
    uint32_t min_bps,
    uint32_t max_bps,
    uint32_t start_bps);

/**
 * Get data channel label
 * @param channel Data channel handle
 * @return Label string (internal pointer, do not free)
 */
WEBRTC_C_API const char* webrtc_dc_get_label(webrtc_data_channel_t channel);

/**
 * Get data channel buffered amount
 * @param channel Data channel handle
 * @return Buffered bytes
 */
WEBRTC_C_API size_t webrtc_dc_get_buffered_amount(webrtc_data_channel_t channel);

/**
 * Close data channel
 * @param channel Data channel handle
 */
WEBRTC_C_API void webrtc_dc_close(webrtc_data_channel_t channel);

/**
 * Set message callback on an existing data channel (for listener-side incoming channels)
 * Updates the pre-registered observer created when the channel was received via on_new_channel.
 * @param pc PeerConnection handle that owns this channel
 * @param channel Data channel handle
 * @param callbacks Callback structure with on_message and user_data
 */
WEBRTC_C_API void webrtc_dc_set_message_callback(webrtc_peer_connection_t pc,
                                                  webrtc_data_channel_t channel,
                                                  const struct webrtc_dc_callbacks* callbacks);

WEBRTC_C_API void webrtc_dc_set_message_callback_ex(
    webrtc_peer_connection_t pc,
    webrtc_data_channel_t channel,
    webrtc_dc_message_ex_cb_t callback,
    void* user_data);

/* ============================================================================
 * Signal Interface Functions (wrapper around signal_interface.h)
 * ============================================================================ */

/**
 * Initialize signal system
 * @param sdk_version SDK version
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_signal_init(uint16_t sdk_version);

/**
 * Uninitialize signal system
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_signal_uninit(void);

/**
 * Create signal listener (device side)
 * @param config Configuration string
 * @param token Token string
 * @param device Device ID
 * @param device_type Device type flags
 * @param callback Signal callback
 * @param user_data User data for callback
 * @param thread RTC thread (can be NULL)
 * @return Signal object handle or NULL on failure
 */
WEBRTC_C_API webrtc_signal_object_t webrtc_signal_listen(
    const char* config,
    const char* token,
    const char* device,
    uint16_t device_type,
    webrtc_signal_cb_t callback,
    void* user_data,
    webrtc_rtc_thread_t thread);

/**
 * Create signal call session (app side)
 * @param config Configuration string
 * @param token Token string
 * @param app_id Application ID
 * @param remote_device Remote device ID
 * @param sdp Local SDP offer
 * @param callback Signal callback
 * @param user_data User data for callback
 * @param timeout_ms Timeout in milliseconds
 * @param link_param Link parameters
 * @param debug_mode Debug mode flag
 * @param thread RTC thread (can be NULL)
 * @return Session object handle or NULL on failure
 */
WEBRTC_C_API webrtc_session_t webrtc_signal_call(
    const char* config,
    const char* token,
    const char* app_id,
    const char* remote_device,
    const char* sdp,
    webrtc_signal_cb_t callback,
    void* user_data,
    int timeout_ms,
    uint16_t link_param,
    uint8_t debug_mode,
    webrtc_rtc_thread_t thread);

/**
 * Send answer SDP
 * @param session Session handle
 * @param sdp Answer SDP string
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_signal_send_answer(webrtc_session_t session, const char* sdp);

/**
 * Send ICE candidates
 * @param session Session handle
 * @param candidates Array of candidate SDP strings
 * @param count Number of candidates
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_signal_send_candidates(webrtc_session_t session,
                                               const char** candidates, int count);

/**
 * Close signal object
 * @param obj Signal object handle
 */
WEBRTC_C_API void webrtc_signal_close(webrtc_signal_object_t obj);

/**
 * Close session
 * @param session Session handle
 * @param close_cb Close callback (can be NULL)
 * @param user_data User data for callback
 */
WEBRTC_C_API void webrtc_session_close(webrtc_session_t session,
                                       void (*close_cb)(void* user_data),
                                       void* user_data);

/**
 * Rebind callback on an existing session (listener side: redirect session events to a per-conn callback)
 * @param session Session handle
 * @param callback New signal callback
 * @param user_data New user data for callback
 */
WEBRTC_C_API void webrtc_session_set_callback(webrtc_session_t session,
                                               webrtc_signal_cb_t callback,
                                               void* user_data);

/**
 * Get session call ID
 * @param session Session handle
 * @param callid Output buffer for call ID
 * @param size Buffer size
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_session_get_callid(webrtc_session_t session,
                                           char* callid, int size);

/**
 * Get local device ID for a session.
 * @param session Session handle
 * @return session-owned local device ID string, or empty string on failure
 */
WEBRTC_C_API const char* webrtc_session_get_deviceid(webrtc_session_t session);

/**
 * Get remote device ID for a session.
 * @param session Session handle
 * @return session-owned remote device ID string, or empty string on failure
 */
WEBRTC_C_API const char* webrtc_session_get_remote_deviceid(webrtc_session_t session);

/**
 * Report P2P link success
 * @param session Session handle
 */
WEBRTC_C_API void webrtc_session_report_p2p_link_success(webrtc_session_t session);

/**
 * Report data channel created
 * @param session Session handle
 * @param channel_name Channel name
 */
WEBRTC_C_API void webrtc_session_report_data_channel_created(
    webrtc_session_t session, const char* channel_name);

/**
 * Set device type for signal listener
 * @param obj Signal object handle (from webrtc_signal_listen)
 * @param device_type Device type flags
 */
WEBRTC_C_API void webrtc_signal_set_device_type(webrtc_signal_object_t obj,
                                                 uint16_t device_type);

/**
 * Set default DataChannel transport mode carried by signal ext data.
 * Call after webrtc_signal_init() and before webrtc_signal_listen()/call().
 */
WEBRTC_C_API void webrtc_signal_set_tgtrp_transport_default(
    uint8_t enable,
    uint16_t mtu,
    uint16_t pacer_max_segments_per_poll);

/* ============================================================================
 * RTC Thread Functions
 * ============================================================================ */

/**
 * Create RTC thread
 * @param stack_size Thread stack size (0 for default)
 * @return Thread handle or NULL on failure
 */
WEBRTC_C_API webrtc_rtc_thread_t webrtc_create_rtc_thread(size_t stack_size);

/**
 * Destroy RTC thread
 * @param thread Thread handle
 */
WEBRTC_C_API void webrtc_destroy_rtc_thread(webrtc_rtc_thread_t thread);

/**
 * Get internal RTC thread created by webrtc_init()
 * This thread is used internally for signal operations
 * @return Thread handle or NULL if not initialized
 */
WEBRTC_C_API webrtc_rtc_thread_t webrtc_get_internal_rtc_thread(void);

/* ============================================================================
 * Statistics Functions (tirtc_stat)
 * ============================================================================ */

/* Forward declaration of opaque type for distribution stat collector */
typedef void* webrtc_distribution_stat_collector_t;

/**
 * Add application event statistic
 * @param uniq_id Unique connection identifier
 * @param event_id Event ID
 * @param data_str Event data string
 */
WEBRTC_C_API void webrtc_tirtc_add_app_event_stat(const char* uniq_id,
                                                   int event_id,
                                                   const char* data_str);

/**
 * Add application elapsed time statistic
 * @param uniq_id Unique connection identifier
 * @param event_id Event ID
 * @param elaps Elapsed time in milliseconds
 * @param data_str Event data string
 */
WEBRTC_C_API void webrtc_tirtc_add_app_elaps_stat(const char* uniq_id,
                                                   int event_id,
                                                   uint32_t elaps,
                                                   const char* data_str);

/**
 * Add device event statistic
 * @param uniq_id Unique connection identifier
 * @param event_id Event ID
 * @param ts Timestamp
 * @param data_str Event data string
 */
WEBRTC_C_API void webrtc_tirtc_add_device_event_stat(const char* uniq_id,
                                                      int event_id,
                                                      uint32_t ts,
                                                      const char* data_str);

/**
 * Add application distribution statistic
 * @param uniq_id Unique connection identifier
 * @param stat_info Distribution stat collector handle
 * @param force Force report flag (0=normal, 1=force)
 */
WEBRTC_C_API void webrtc_tirtc_add_app_distribution_stat(
    const char* uniq_id,
    webrtc_distribution_stat_collector_t stat_info,
    uint8_t force);

/**
 * Reset application distribution statistic
 * @param stat_info Distribution stat collector handle
 */
WEBRTC_C_API void webrtc_tirtc_reset_app_distribution_stat(
    webrtc_distribution_stat_collector_t stat_info);

/**
 * Create connection statistic tracker
 * Uses internal network thread automatically
 * @param uniq_id Unique connection identifier
 * @param app_id Application ID
 * @param device_id Device ID
 */
WEBRTC_C_API void webrtc_tirtc_create_conn_stat(const char* uniq_id,
                                                 const char* app_id,
                                                 const char* device_id);

/**
 * Destroy connection statistic tracker
 * @param uniq_id Unique connection identifier
 */
WEBRTC_C_API void webrtc_tirtc_destroy_conn_stat(const char* uniq_id);

/**
 * Report statistics immediately and reset counters
 * @param uniq_id Unique connection identifier
 */
WEBRTC_C_API void webrtc_tirtc_conn_stat_report_and_reset(const char* uniq_id);

/**
 * Set the statistics report URL for a connection
 * @param uniq_id Unique connection identifier
 * @param url Report URL string
 */
WEBRTC_C_API void webrtc_tirtc_conn_stat_set_report_url(const char* uniq_id, const char* url);

/**
 * Add a TURN server's real IP to the PeerConnection for relay classification.
 * @param pc PeerConnection handle
 * @param ip IP string (from signal_turn_info_t.turn_real_ip.content)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_add_turn_server_ip(webrtc_peer_connection_t pc, const char* ip);

/* ============================================================================
 * Signal Events Functions
 * ============================================================================ */

typedef void (*webrtc_tirtc_signal_event_cb_t)(void* user_data,
                                                const void* ev);

/**
 * Iterate over signal events, calling cb for each one
 * @param events  Pointer to tirtc_signal_events_t (from ev_data->payload)
 * @param cb      Per-event callback
 * @param user_data Opaque pointer forwarded to cb
 */
WEBRTC_C_API void webrtc_tirtc_signal_events_list(void* events,
                                                   webrtc_tirtc_signal_event_cb_t cb,
                                                   void* user_data);

/* ============================================================================
 * Utility Functions
 * ============================================================================ */

/**
 * Set signal callback type
 * @param type Callback type (0=SDP, 1=CMD)
 */
WEBRTC_C_API void webrtc_signal_set_callback_type(int type);

/**
 * Get API version
 * @return Version string
 */
WEBRTC_C_API const char* webrtc_c_api_version(void);

/**
 * Generate enhanced APPID with counter, platform prefix and UUID
 * Uses independent global counter and UUID (not shared with PeerConnection::StartCallV2)
 * Format: {hex_counter}{platform_prefix}{original_appid}-{uuid}
 * @param original_appid Original application ID
 * @param output Output buffer for enhanced APPID
 * @param output_size Output buffer size (recommended >= 256)
 * @return 0 on success, -1 on failure
 */
WEBRTC_C_API int webrtc_generate_enhanced_appid(const char* original_appid,
                                                 char* output,
                                                 size_t output_size);

/* ============================================================================
 * Logging Functions
 * ============================================================================ */

/**
 * Set WebRTC log callback to receive internal WebRTC logs
 * @param callback Log callback function (NULL to disable)
 * @param min_level Minimum log severity level to capture
 *
 * This function registers a callback to receive formatted log messages from
 * WebRTC internals. The callback will be invoked from WebRTC's internal threads.
 *
 * Example:
 *   void my_log_handler(const char* msg, webrtc_log_level_t level) {
 *       printf("[WebRTC-%d] %s\n", level, msg);
 *   }
 *   webrtc_set_log_callback(my_log_handler, WEBRTC_LOG_INFO);
 */
WEBRTC_C_API void webrtc_set_log_callback(webrtc_log_callback_t callback,
                                          webrtc_log_level_t min_level);

/**
 * Remove WebRTC log callback
 *
 * Unregisters the previously set log callback and restores default logging
 * behavior (logs to console/debug output).
 */
WEBRTC_C_API void webrtc_remove_log_callback(void);

/**
 * Get the underlying PeerConnection pointer value for log correlation.
 * Returns the same value printed as `peer_connection=` in peer_connection.cc logs.
 * Useful for correlating tgtrp-level logs with lower-layer WebRTC logs.
 * @param pc PeerConnection handle
 * @return Raw PeerConnectionInterface* address as uint64_t, or 0 if invalid
 */
WEBRTC_C_API uint64_t webrtc_get_pc_log_id(webrtc_peer_connection_t pc);

#ifdef __cplusplus
}
#endif

#endif  // API_WEBRTC_C_API_H_
