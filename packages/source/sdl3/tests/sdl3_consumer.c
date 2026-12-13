/* A small SDL3 program for verify_sdl3.py.
 *
 * It prints the SDL version it was compiled against and the one it runs on,
 * and the video and audio drivers the library was built with. On whatever
 * video and audio driver the environment selects (verify_sdl3.py uses SDL's
 * dummy drivers, and the X11 driver against an Xvfb server) it creates a
 * window and a software renderer, draws, reads a pixel back, and plays a
 * short tone. With the argument `gl` it also loads the OpenGL library
 * through SDL. Last it prints every shared library the process mapped, so
 * the caller can see where libSDL3 and the libraries it links or opens at
 * run time came from (`ldd` does not show what is opened with dlopen()).
 * It exits 0 only if every check passed.
 */
#include <SDL3/SDL.h>

#include <stdio.h>
#include <string.h>

static int failures = 0;

#define CHECK(cond, what)                                              \
  do {                                                                 \
    if (!(cond)) {                                                     \
      fprintf(stderr, "FAIL: %s: %s\n", what, SDL_GetError());         \
      failures++;                                                      \
    } else {                                                           \
      printf("ok: %s\n", what);                                        \
    }                                                                  \
  } while (0)

static void print_drivers(void) {
  for (int i = 0; i < SDL_GetNumVideoDrivers(); i++) {
    printf("video-driver %s\n", SDL_GetVideoDriver(i));
  }
  for (int i = 0; i < SDL_GetNumAudioDrivers(); i++) {
    printf("audio-driver %s\n", SDL_GetAudioDriver(i));
  }
}

static void check_video(void) {
  SDL_Window *window = SDL_CreateWindow("sdl3-consumer", 64, 32, 0);
  CHECK(window != NULL, "create a window");
  if (window == NULL) return;
  SDL_Renderer *renderer = SDL_CreateRenderer(window, SDL_SOFTWARE_RENDERER);
  CHECK(renderer != NULL, "create a software renderer");
  if (renderer != NULL) {
    CHECK(SDL_SetRenderDrawColor(renderer, 10, 200, 30, 255),
          "set the draw colour");
    CHECK(SDL_RenderClear(renderer), "clear the target");
    SDL_Surface *pixels = SDL_RenderReadPixels(renderer, NULL);
    CHECK(pixels != NULL, "read the target back");
    if (pixels != NULL) {
      Uint8 r = 0, g = 0, b = 0, a = 0;
      CHECK(SDL_ReadSurfacePixel(pixels, 1, 1, &r, &g, &b, &a),
            "read one pixel");
      CHECK(r == 10 && g == 200 && b == 30, "the pixel has the drawn colour");
      SDL_DestroySurface(pixels);
    }
    CHECK(SDL_RenderPresent(renderer), "present");
    SDL_DestroyRenderer(renderer);
  }
  SDL_DestroyWindow(window);
}

static void check_audio(void) {
  SDL_AudioSpec spec;
  spec.format = SDL_AUDIO_S16;
  spec.channels = 1;
  spec.freq = 44100;
  SDL_AudioStream *stream = SDL_OpenAudioDeviceStream(
      SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, NULL, NULL);
  CHECK(stream != NULL, "open the default playback device");
  if (stream == NULL) return;
  /* A tenth of a second of a square wave. */
  static Sint16 tone[4410];
  for (int i = 0; i < 4410; i++) tone[i] = (i / 50) % 2 ? 8000 : -8000;
  CHECK(SDL_PutAudioStreamData(stream, tone, (int)sizeof tone),
        "queue a tone");
  CHECK(SDL_ResumeAudioStreamDevice(stream), "start playback");
  SDL_Delay(50);
  SDL_DestroyAudioStream(stream);
}

static void check_gl(void) {
  CHECK(SDL_GL_LoadLibrary(NULL), "load the OpenGL library");
  CHECK(SDL_GL_GetProcAddress("glClear") != NULL, "look up glClear");
  SDL_GL_UnloadLibrary();
}

static void print_loaded_libraries(void) {
#ifdef __linux__
  FILE *maps = fopen("/proc/self/maps", "r");
  if (maps == NULL) return;
  char line[4096], last[4096] = "";
  while (fgets(line, sizeof line, maps) != NULL) {
    char *path = strchr(line, '/');
    if (path == NULL || strstr(path, ".so") == NULL) continue;
    path[strcspn(path, "\n")] = '\0';
    if (strcmp(path, last) == 0) continue;
    snprintf(last, sizeof last, "%s", path);
    printf("loaded %s\n", path);
  }
  fclose(maps);
#endif
}

int main(int argc, char **argv) {
  const int want_gl = argc > 1 && strcmp(argv[1], "gl") == 0;
  const int linked = SDL_GetVersion();
  printf("SDL3 (compiled) %d.%d.%d\n", SDL_MAJOR_VERSION, SDL_MINOR_VERSION,
         SDL_MICRO_VERSION);
  printf("SDL3 (linked) %d.%d.%d\n", SDL_VERSIONNUM_MAJOR(linked),
         SDL_VERSIONNUM_MINOR(linked), SDL_VERSIONNUM_MICRO(linked));
  printf("SDL revision %s\n", SDL_GetRevision());
  print_drivers();
  if (!SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_EVENTS)) {
    fprintf(stderr, "FAIL: SDL_Init: %s\n", SDL_GetError());
    print_loaded_libraries();
    return 1;
  }
  printf("video driver %s, audio driver %s\n", SDL_GetCurrentVideoDriver(),
         SDL_GetCurrentAudioDriver());
  check_video();
  check_audio();
  if (want_gl) check_gl();
  print_loaded_libraries();
  SDL_Quit();
  printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
