/* A small OpenAL program that needs no audio device or sound server.
 *
 * It opens OpenAL Soft's loopback device (ALC_SOFT_loopback), plays a
 * 440 Hz tone through a source and renders the mix into memory, so the
 * whole path from alBufferData to the mixer runs without a backend.
 * verify_openal.py builds and runs it against the recipe's install, once
 * compiled by hand and once through CMake's FindOpenAL. It includes the
 * headers the way FindOpenAL's include directory expects (`al.h`), or with
 * the `AL/` prefix when OPENAL_AL_PREFIX is defined. It exits 0 only if
 * every check passed.
 */
#ifdef OPENAL_AL_PREFIX
#include <AL/al.h>
#include <AL/alc.h>
#include <AL/alext.h>
#else
#include <al.h>
#include <alc.h>
#include <alext.h>
#endif

#include <math.h>
#include <stdio.h>
#include <stdlib.h>

static int failures = 0;

#define CHECK(cond, what)                       \
  do {                                          \
    if (!(cond)) {                              \
      fprintf(stderr, "FAIL: %s\n", what);      \
      failures++;                               \
    } else {                                    \
      printf("ok: %s\n", what);                 \
    }                                           \
  } while (0)

enum { RATE = 44100, TONE_FRAMES = RATE / 10, RENDER_FRAMES = 2048 };

int main(void) {
  CHECK(alcIsExtensionPresent(NULL, "ALC_SOFT_loopback") == ALC_TRUE,
        "ALC_SOFT_loopback is available");
  LPALCLOOPBACKOPENDEVICESOFT open_loopback =
      (LPALCLOOPBACKOPENDEVICESOFT)alcGetProcAddress(
          NULL, "alcLoopbackOpenDeviceSOFT");
  LPALCRENDERSAMPLESSOFT render =
      (LPALCRENDERSAMPLESSOFT)alcGetProcAddress(NULL, "alcRenderSamplesSOFT");
  if (open_loopback == NULL || render == NULL) {
    fprintf(stderr, "FAIL: the loopback functions are missing\n");
    return 1;
  }

  ALCdevice *device = open_loopback(NULL);
  CHECK(device != NULL, "open the loopback device");
  if (device == NULL) return 1;
  ALCint attrs[] = {ALC_FORMAT_CHANNELS_SOFT, ALC_STEREO_SOFT,
                    ALC_FORMAT_TYPE_SOFT, ALC_SHORT_SOFT,
                    ALC_FREQUENCY, RATE, 0};
  ALCcontext *context = alcCreateContext(device, attrs);
  CHECK(context != NULL && alcMakeContextCurrent(context) == ALC_TRUE,
        "create and select a context");
  if (context == NULL) return 1;
  printf("AL_VERSION %s\nAL_RENDERER %s\nAL_VENDOR %s\n",
         alGetString(AL_VERSION), alGetString(AL_RENDERER),
         alGetString(AL_VENDOR));

  static short tone[TONE_FRAMES];
  for (int i = 0; i < TONE_FRAMES; i++)
    tone[i] = (short)(16000.0 * sin(2.0 * 3.14159265358979 * 440.0 * i / RATE));
  ALuint buffer = 0, source = 0;
  alGenBuffers(1, &buffer);
  alBufferData(buffer, AL_FORMAT_MONO16, tone, sizeof tone, RATE);
  alGenSources(1, &source);
  alSourcei(source, AL_BUFFER, (ALint)buffer);
  alSourcePlay(source);
  CHECK(alGetError() == AL_NO_ERROR, "queue a tone on a source");

  static short mix[RENDER_FRAMES * 2];
  render(device, mix, RENDER_FRAMES);
  long long energy = 0;
  for (int i = 0; i < RENDER_FRAMES * 2; i++) energy += labs((long)mix[i]);
  printf("rendered energy %lld\n", energy);
  CHECK(energy > 0, "the rendered mix is not silent");

  ALint state = 0;
  alGetSourcei(source, AL_SOURCE_STATE, &state);
  CHECK(state == AL_PLAYING, "the source is still playing");

  alSourceStop(source);
  alDeleteSources(1, &source);
  alDeleteBuffers(1, &buffer);
  CHECK(alGetError() == AL_NO_ERROR, "release the source and buffer");
  alcMakeContextCurrent(NULL);
  alcDestroyContext(context);
  CHECK(alcCloseDevice(device) == ALC_TRUE, "close the device");
  printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
