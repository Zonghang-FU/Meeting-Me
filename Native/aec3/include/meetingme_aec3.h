#ifndef MEETINGME_AEC3_H
#define MEETINGME_AEC3_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct MeetingMeAec3 MeetingMeAec3;

MeetingMeAec3 * _Nullable mm_aec3_create(int32_t sample_rate_hz, int32_t enable_ns);

int32_t mm_aec3_analyze_render(
    MeetingMeAec3 * _Nonnull handle,
    const int16_t * _Nonnull render_pcm,
    size_t frame_len
);

int32_t mm_aec3_process_capture(
    MeetingMeAec3 * _Nonnull handle,
    const int16_t * _Nonnull capture_pcm,
    int16_t * _Nonnull out_pcm,
    size_t frame_len,
    int32_t stream_delay_ms
);

void mm_aec3_destroy(MeetingMeAec3 * _Nullable handle);

#ifdef __cplusplus
}
#endif

#endif
