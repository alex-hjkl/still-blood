// Wrap only the temporary test build. Commands enter the real synchronized inbox.
#define bmc_next adapter_next
#define bmc_destroy adapter_destroy
#include "adapter.inc"
#undef bmc_next
#undef bmc_destroy
#include <assert.h>

static int stage;

int bmc_next(uintptr_t handle, uint32_t ms, double *value) {
    @autoreleasepool {
        BMCSession *session = (__bridge BMCSession *)(void *)handle;
        BMCInbox *box = session->inbox;
        MPNowPlayingInfoCenter *info = MPNowPlayingInfoCenter.defaultCenter;
        NSDictionary *data = info.nowPlayingInfo;
        double pos = [data[MPNowPlayingInfoPropertyElapsedPlaybackTime] doubleValue];
        BOOL playing = info.playbackState == MPNowPlayingPlaybackStatePlaying;
        NSString *title = data[MPMediaItemPropertyTitle];
        assert([data[MPMediaItemPropertyPlaybackDuration] doubleValue] == 30);
        assert(data[MPMediaItemPropertyArtwork] && session->artData && !session->artURL);
        @synchronized (box) {
            switch (stage) {
                case 0:
                    assert(playing && [title isEqual:@"Probe 1"]);
                    assert(push(&box->queue, Pause, 0));
                    break;
                case 1:
                    assert(!playing && push(&box->queue, Position, 12000000));
                    break;
                case 2:
                    assert(!playing && pos == 12 && push(&box->queue, Play, 0));
                    break;
                case 3:
                    assert(playing && push(&box->queue, Next, 0));
                    assert(push(&box->queue, Position, 23000000));
                    assert(push(&box->queue, Next, 0));
                    break;
                case 4:
                    assert([title isEqual:@"Probe 2"] && pos < 1);
                    break;
                case 5:
                    assert([title isEqual:@"Probe 3"] && pos < 1);
                    if (!allows(&box->queue.current, Position)) return 0;
                    assert(push(&box->queue, Position, 29000000));
                    break;
                case 6:
                    if (![title isEqual:@"Probe 4"]) return 0;
                    assert(playing && pos < 1 && !allows(&box->queue.current, Next));
                    assert(push(&box->queue, Stop, 0));
                    break;
                default: assert(false);
            }
            stage++;
        }
    }
    return adapter_next(handle, ms, value);
}

void bmc_destroy(uintptr_t handle) {
    adapter_destroy(handle);
    assert(stage == 7 && !MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo);
}
