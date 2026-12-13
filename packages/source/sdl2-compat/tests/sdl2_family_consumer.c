/* A small SDL2 program for verify_sdl2_family.py: the SDL2 API (sdl2-compat
 * on SDL3) and SDL2_ttf, included the way Neverball and OpenTTD include
 * them (`SDL.h` and `SDL_ttf.h` from the `SDL2/` include directory).
 *
 * It prints the versions it was compiled against and the ones it runs on.
 * On whatever video and audio driver the environment selects
 * (verify_sdl2_family.py uses SDL's dummy drivers, and the X11 driver
 * against an Xvfb server) it creates a window, fills and presents its
 * surface, and plays a short tone. With a font file as its argument,
 * SDL2_ttf renders a line of text through FreeType. Last it prints every
 * shared library the process mapped, so the caller can see which SDL3
 * sdl2-compat opened at run time (dlopen(), which `ldd` does not show).
 * It exits 0 only if every check passed.
 */
#include <SDL.h>
#include <SDL_ttf.h>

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

static void print_version(const char *name, const SDL_version *v) {
  printf("%s %d.%d.%d\n", name, v->major, v->minor, v->patch);
}

static void check_core(void) {
  SDL_version compiled, linked;
  SDL_VERSION(&compiled);
  SDL_GetVersion(&linked);
  print_version("SDL2 API (compiled)", &compiled);
  print_version("SDL2 API (linked)", &linked);
  printf("SDL revision %s\n", SDL_GetRevision());
  CHECK(linked.major == 2 && linked.minor >= 30, "SDL2 API is 2.30 or later");

  SDL_Window *window = SDL_CreateWindow("consumer", SDL_WINDOWPOS_UNDEFINED,
                                        SDL_WINDOWPOS_UNDEFINED, 64, 32, 0);
  CHECK(window != NULL, "create a window");
  if (window != NULL) {
    SDL_Surface *surface = SDL_GetWindowSurface(window);
    CHECK(surface != NULL, "get the window surface");
    if (surface != NULL) {
      CHECK(SDL_FillRect(surface, NULL,
                         SDL_MapRGB(surface->format, 10, 20, 30)) == 0,
            "fill the window surface");
      CHECK(SDL_UpdateWindowSurface(window) == 0, "present the surface");
    }
    SDL_DestroyWindow(window);
  }
}

static void check_audio(void) {
  SDL_AudioSpec want, have;
  SDL_zero(want);
  want.freq = 44100;
  want.format = AUDIO_S16SYS;
  want.channels = 1;
  want.samples = 1024;
  SDL_AudioDeviceID device = SDL_OpenAudioDevice(NULL, 0, &want, &have, 0);
  CHECK(device != 0, "open the default playback device");
  if (device == 0) return;
  /* A tenth of a second of a square wave. */
  static Sint16 tone[4410];
  for (int i = 0; i < 4410; i++) tone[i] = (i / 50) % 2 ? 8000 : -8000;
  CHECK(SDL_QueueAudio(device, tone, sizeof tone) == 0, "queue a tone");
  SDL_PauseAudioDevice(device, 0);
  SDL_Delay(50);
  SDL_CloseAudioDevice(device);
}

static void check_ttf(const char *font_path) {
  SDL_version compiled;
  SDL_TTF_VERSION(&compiled);
  print_version("SDL2_ttf (compiled)", &compiled);
  print_version("SDL2_ttf (linked)", TTF_Linked_Version());
  CHECK(TTF_Init() == 0, "TTF_Init");
  int major = 0, minor = 0, patch = 0;
  TTF_GetFreeTypeVersion(&major, &minor, &patch);
  printf("FreeType %d.%d.%d\n", major, minor, patch);
  CHECK(major == 2, "SDL2_ttf reports FreeType 2");
  TTF_GetHarfBuzzVersion(&major, &minor, &patch);
  printf("HarfBuzz %d.%d.%d\n", major, minor, patch);
  if (font_path != NULL) {
    TTF_Font *font = TTF_OpenFont(font_path, 16);
    CHECK(font != NULL, "open the font");
    if (font != NULL) {
      SDL_Color white = {255, 255, 255, 255};
      SDL_Surface *text = TTF_RenderUTF8_Blended(font, "Neverball", white);
      CHECK(text != NULL && text->w > 0 && text->h > 0, "render text");
      if (text != NULL) {
        printf("rendered %dx%d\n", text->w, text->h);
        SDL_FreeSurface(text);
      }
      TTF_CloseFont(font);
    }
  }
  TTF_Quit();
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
  if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_TIMER |
               SDL_INIT_EVENTS) != 0) {
    fprintf(stderr, "FAIL: SDL_Init: %s\n", SDL_GetError());
    print_loaded_libraries();
    return 1;
  }
  printf("video driver %s, audio driver %s\n", SDL_GetCurrentVideoDriver(),
         SDL_GetCurrentAudioDriver());
  check_core();
  check_audio();
  check_ttf(argc > 1 ? argv[1] : NULL);
  print_loaded_libraries();
  SDL_Quit();
  printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
