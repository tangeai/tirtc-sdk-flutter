/*
 *  Copyright 2015 The WebRTC project authors. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license
 *  that can be found in the LICENSE file in the root of the source
 *  tree. An additional intellectual property rights grant can be found
 *  in the file PATENTS.  All contributing project authors may
 *  be found in the AUTHORS file in the root of the source tree.
 */

#import <AvailabilityMacros.h>
#import <Foundation/Foundation.h>

#import <WebRTC/RTCMacros.h>

NS_ASSUME_NONNULL_BEGIN

RTC_OBJC_EXPORT
@interface RTC_OBJC_TYPE (RTCDataBuffer) : NSObject

/** NSData representation of the underlying buffer. */
@property(nonatomic, readonly) NSData *data;

/** Indicates whether `data` contains UTF-8 or binary data. */
@property(nonatomic, readonly) BOOL isBinary;

- (instancetype)init NS_UNAVAILABLE;

/**
 * Initialize an RTCDataBuffer from NSData. `isBinary` indicates whether `data`
 * contains UTF-8 or binary data.
 */
- (instancetype)initWithData:(NSData *)data isBinary:(BOOL)isBinary;

@end

RTC_OBJC_EXPORT
@interface RTC_OBJC_TYPE (RTCDataTimeStatInfo) : NSObject
@property(nonatomic, assign) int64_t sndTs;
@property(nonatomic, assign) int64_t recvTs;
@property(nonatomic, assign) int dev2appDiff;
@property(nonatomic, assign) int sndBuff;
@property(nonatomic, assign) int elaps;
@property(nonatomic, assign) int ping;
@property(nonatomic, assign) uint8_t transportType;
@property(nonatomic, assign) uint8_t mediaType;
@property(nonatomic, assign) uint8_t streamId;
@property(nonatomic, assign) uint8_t frameType;
@property(nonatomic, assign) uint16_t dataChannelId;
@property(nonatomic, assign) uint8_t peerState;
@property(nonatomic, assign) uint8_t hasDebugPingHeader;
@property(nonatomic, assign) uint32_t payloadSize;
@property(nonatomic, assign) uint32_t sendBufferBytes;
@property(nonatomic, assign) uint32_t ondataOffset;
@property(nonatomic, assign) int32_t debugTimeDiffMs;
@property(nonatomic, assign) uint64_t debugSendTimeMs;
@property(nonatomic, assign) uint32_t debugDevicePingMs;
@property(nonatomic, assign) uint32_t debugPingElapsedMs;
@property(nonatomic, assign) uint32_t frameId;
@property(nonatomic, assign) uint32_t sendTsSpanMs;
@property(nonatomic, assign) uint32_t firstSendTsMs;
@property(nonatomic, assign) uint32_t receiveMsSpan;
@property(nonatomic, assign) uint32_t deliverySinceFirstSeenMs;
@property(nonatomic, assign) uint32_t deliveryRttMs;
@property(nonatomic, assign) uint32_t localRttMs;
@property(nonatomic, assign) uint32_t peerRttMs;
@property(nonatomic, assign) uint32_t nackSendCount;
@property(nonatomic, assign) uint32_t retransmitSegmentCount;
@property(nonatomic, assign) uint16_t senderPendingWaitMs;
@property(nonatomic, assign) uint8_t senderPendingQueueLength;
@property(nonatomic, assign) uint16_t pacerQueueCountMax;
@property(nonatomic, assign) uint16_t pacerQueueWaitMsMax;
@property(nonatomic, assign) uint32_t sendQualityObservationSampleCount;
@property(nonatomic, assign) uint8_t sendQualityCongested;
@property(nonatomic, assign) uint32_t sendQualityLossRatePpm;
@property(nonatomic, assign) uint32_t sendQualityObservedBitrateBps;
@property(nonatomic, assign) uint32_t recvQualityObservationSampleCount;
@property(nonatomic, assign) uint8_t recvQualityCongested;
@property(nonatomic, assign) uint32_t recvQualityLossRatePpm;
@property(nonatomic, assign) uint32_t recvQualityObservedBitrateBps;

- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithSndTs:(int64_t)sndTs
                      recvTs:(int64_t)recvTs
                 dev2appDiff:(int)dev2appDiff
                     sndBuff:(int)sndBuff
                      elaps:(int)elaps
                       ping:(int)ping;

@end



@class RTC_OBJC_TYPE(RTCDataChannel);
RTC_OBJC_EXPORT
@protocol RTC_OBJC_TYPE
(RTCDataChannelDelegate)<NSObject>

    /** The data channel state changed. */
    - (void)dataChannelDidChangeState : (RTC_OBJC_TYPE(RTCDataChannel) *)dataChannel;

@optional
/** The data channel successfully received a data buffer. */
- (void)dataChannel:(RTC_OBJC_TYPE(RTCDataChannel) *)dataChannel
    didReceiveMessageWithBuffer:(RTC_OBJC_TYPE(RTCDataBuffer) *)buffer;

/** The data channel successfully received a data buffer with transport stats. */
- (void)dataChannel:(RTC_OBJC_TYPE(RTCDataChannel) *)dataChannel
    didReceiveMessageWithBuffer:(RTC_OBJC_TYPE(RTCDataBuffer) *)buffer
      statInfo:(RTCDataTimeStatInfo *)statInfo;

/** The data channel's `bufferedAmount` changed. */
- (void)dataChannel:(RTC_OBJC_TYPE(RTCDataChannel) *)dataChannel
    didChangeBufferedAmount:(uint64_t)amount;

@end

/** Represents the state of the data channel. */
typedef NS_ENUM(NSInteger, RTCDataChannelState) {
  RTCDataChannelStateConnecting,
  RTCDataChannelStateOpen,
  RTCDataChannelStateClosing,
  RTCDataChannelStateClosed,
};

RTC_OBJC_EXPORT
@interface RTC_OBJC_TYPE (RTCDataChannel) : NSObject

/**
 * A label that can be used to distinguish this data channel from other data
 * channel objects.
 */
@property(nonatomic, readonly) NSString *label;

/** Whether the data channel can send messages in unreliable mode. */
@property(nonatomic, readonly) BOOL isReliable DEPRECATED_ATTRIBUTE;

/** Returns whether this data channel is ordered or not. */
@property(nonatomic, readonly) BOOL isOrdered;

/** Deprecated. Use maxPacketLifeTime. */
@property(nonatomic, readonly) NSUInteger maxRetransmitTime DEPRECATED_ATTRIBUTE;

/**
 * The length of the time window (in milliseconds) during which transmissions
 * and retransmissions may occur in unreliable mode.
 */
@property(nonatomic, readonly) uint16_t maxPacketLifeTime;

/**
 * The maximum number of retransmissions that are attempted in unreliable mode.
 */
@property(nonatomic, readonly) uint16_t maxRetransmits;

/**
 * The name of the sub-protocol used with this data channel, if any. Otherwise
 * this returns an empty string.
 */
@property(nonatomic, readonly) NSString *protocol;

/**
 * Returns whether this data channel was negotiated by the application or not.
 */
@property(nonatomic, readonly) BOOL isNegotiated;

/** Deprecated. Use channelId. */
@property(nonatomic, readonly) NSInteger streamId DEPRECATED_ATTRIBUTE;

/** The identifier for this data channel. */
@property(nonatomic, readonly) int channelId;

/** The state of the data channel. */
@property(nonatomic, readonly) RTCDataChannelState readyState;

/**
 * The number of bytes of application data that have been queued using
 * `sendData:` but that have not yet been transmitted to the network.
 */
@property(nonatomic, readonly) uint64_t bufferedAmount;

/** The delegate for this data channel. */
@property(nonatomic, weak) id<RTC_OBJC_TYPE(RTCDataChannelDelegate)> delegate;

- (instancetype)init NS_UNAVAILABLE;

/** Closes the data channel. */
- (void)close;

/** Attempt to send `data` on this data channel's underlying data transport. */
- (BOOL)sendData:(RTC_OBJC_TYPE(RTCDataBuffer) *)data;

/** Attempt to send media data with TGTRP metadata. */
- (BOOL)sendMediaData:(RTC_OBJC_TYPE(RTCDataBuffer) *)data
             streamId:(uint8_t)streamId
            mediaType:(uint8_t)mediaType
            frameType:(uint8_t)frameType;

@end

NS_ASSUME_NONNULL_END
