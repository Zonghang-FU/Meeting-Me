use std::slice;

use sonora::config::{EchoCanceller, HighPassFilter, NoiseSuppression, NoiseSuppressionLevel};
use sonora::{AudioProcessing, Config, StreamConfig};

pub struct MeetingMeAec3 {
    apm: AudioProcessing,
    frame_samples: usize,
    render_scratch: Vec<i16>,
    capture_scratch: Vec<i16>,
}

/// Create a mono WebRTC AEC3 processor (16 kHz / 32 kHz / 48 kHz; Meeting Me uses 16 kHz = 160 samples per 10 ms).
#[no_mangle]
pub extern "C" fn mm_aec3_create(sample_rate_hz: i32, enable_ns: i32) -> *mut MeetingMeAec3 {
    let rate = match sample_rate_hz {
        8000 | 16000 | 32000 | 48000 => sample_rate_hz as u32,
        _ => return std::ptr::null_mut(),
    };
    let stream = StreamConfig::new(rate, 1);
    let frame_samples = stream.num_samples();
    let config = Config {
        high_pass_filter: Some(HighPassFilter {
            apply_in_full_band: true,
        }),
        echo_canceller: Some(EchoCanceller::default()),
        noise_suppression: if enable_ns != 0 {
            Some(NoiseSuppression {
                level: NoiseSuppressionLevel::Moderate,
                analyze_linear_aec_output_when_available: true,
            })
        } else {
            None
        },
        ..Config::default()
    };
    let apm = AudioProcessing::builder()
        .config(config)
        .capture_config(stream)
        .render_config(stream)
        .build();
    let state = Box::new(MeetingMeAec3 {
        apm,
        frame_samples,
        render_scratch: vec![0i16; frame_samples],
        capture_scratch: vec![0i16; frame_samples],
    });
    Box::into_raw(state)
}

/// Feed one 10 ms render (far-end / system playback) frame into AEC3.
#[no_mangle]
pub unsafe extern "C" fn mm_aec3_analyze_render(
    handle: *mut MeetingMeAec3,
    render_pcm: *const i16,
    frame_len: usize,
) -> i32 {
    if handle.is_null() || render_pcm.is_null() {
        return -1;
    }
    let state = &mut *handle;
    if frame_len != state.frame_samples {
        return -2;
    }
    let input = slice::from_raw_parts(render_pcm, frame_len);
    match state.apm.process_render_i16(input, &mut state.render_scratch) {
        Ok(()) => 0,
        Err(_) => -3,
    }
}

/// Process one 10 ms capture (near-end / microphone) frame through AEC3 + optional NS.
/// `capture_pcm` and `out_pcm` may safely point to the same buffer.
#[no_mangle]
pub unsafe extern "C" fn mm_aec3_process_capture(
    handle: *mut MeetingMeAec3,
    capture_pcm: *const i16,
    out_pcm: *mut i16,
    frame_len: usize,
    stream_delay_ms: i32,
) -> i32 {
    if handle.is_null() || capture_pcm.is_null() || out_pcm.is_null() {
        return -1;
    }
    let state = &mut *handle;
    if frame_len != state.frame_samples {
        return -2;
    }
    if stream_delay_ms >= 0 {
        let clamped = stream_delay_ms.min(500);
        let _ = state.apm.set_stream_delay_ms(clamped);
    }
    let input = slice::from_raw_parts(capture_pcm, frame_len);
    state.capture_scratch.copy_from_slice(input);
    let output = slice::from_raw_parts_mut(out_pcm, frame_len);
    match state
        .apm
        .process_capture_i16(&state.capture_scratch, output)
    {
        Ok(()) => 0,
        Err(_) => -3,
    }
}

/// Free the processor handle. Safe to call with NULL.
#[no_mangle]
pub unsafe extern "C" fn mm_aec3_destroy(handle: *mut MeetingMeAec3) {
    if !handle.is_null() {
        drop(Box::from_raw(handle));
    }
}
