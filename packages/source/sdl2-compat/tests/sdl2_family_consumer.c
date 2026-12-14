/* A small SDL2 program that uses the SDL2 API (sdl2-compat on SDL3) and each
 * add-on library: SDL2_ttf, SDL2_image, SDL2_mixer and SDL2_net.
 *
 * It needs no display, audio device or network: verify_sdl2_family.py runs
 * it with SDL's dummy video and audio drivers, and the network check stays
 * on the loopback interface. It prints the version of every library it
 * linked, then exits 0 only if each check passed.
 *
 * Usage: sdl2_family_consumer [font.ttf]
 * With a font, SDL2_ttf also renders a line of text through FreeType;
 * without one it only checks the libraries' versions.
 */
#include <SDL.h>
#include <SDL_image.h>
#include <SDL_mixer.h>
#include <SDL_net.h>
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

/* A 2x2 RGBA PNG (red, green, blue, white). */
static unsigned char jpeg_buffer[16384];

static const unsigned char png_2x2[] = {
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x02,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x72, 0xb6, 0x0d, 0x24, 0x00, 0x00, 0x00,
    0x12, 0x49, 0x44, 0x41, 0x54, 0x78, 0xda, 0x63, 0xf8, 0xcf, 0xc0, 0xf0,
    0x1f, 0x0c, 0x81, 0x34, 0x18, 0x00, 0x00, 0x49, 0xc8, 0x09, 0xf7, 0x03,
    0xd9, 0x64, 0xf1, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae,
    0x42, 0x60, 0x82};

static void check_core(void) {
  SDL_version compiled, linked;
  SDL_VERSION(&compiled);
  SDL_GetVersion(&linked);
  print_version("SDL2 API (compiled)", &compiled);
  print_version("SDL2 API (linked)", &linked);
  printf("SDL revision %s\n", SDL_GetRevision());
  CHECK(linked.major == 2 && linked.minor >= 30, "SDL2 API is 2.30 or later");

  /* The video drivers SDL3 was built with: the recipe asks for Wayland and
   * X11 (and the dummy driver this program runs on). */
  int have_wayland = 0, have_x11 = 0;
  for (int i = 0; i < SDL_GetNumVideoDrivers(); i++) {
    const char *name = SDL_GetVideoDriver(i);
    printf("video driver available: %s\n", name);
    if (strcmp(name, "wayland") == 0) have_wayland = 1;
    if (strcmp(name, "x11") == 0) have_x11 = 1;
  }
  CHECK(have_wayland, "SDL3 has the Wayland video driver");
  CHECK(have_x11, "SDL3 has the X11 video driver");

  SDL_Window *window = SDL_CreateWindow("consumer", SDL_WINDOWPOS_UNDEFINED,
                                        SDL_WINDOWPOS_UNDEFINED, 64, 32, 0);
  CHECK(window != NULL, "create a window (dummy video driver)");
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
  /* The recipe builds SDL2_ttf with SDL2TTF_HARFBUZZ=OFF. */
  CHECK(major == 0 && minor == 0 && patch == 0,
        "SDL2_ttf was built without HarfBuzz, as its recipe asks");
  if (font_path != NULL) {
    TTF_Font *font = TTF_OpenFont(font_path, 16);
    CHECK(font != NULL, "open the font");
    if (font != NULL) {
      SDL_Color white = {255, 255, 255, 255};
      SDL_Surface *text = TTF_RenderUTF8_Blended(font, "Neverball", white);
      CHECK(text != NULL && text->w > 0 && text->h > 0, "render text");
      SDL_FreeSurface(text);
      TTF_CloseFont(font);
    }
  }
  TTF_Quit();
}

static unsigned char *put_be32(unsigned char *p, unsigned v) {
  p[0] = v >> 24; p[1] = v >> 16; p[2] = v >> 8; p[3] = v;
  return p + 4;
}

static unsigned char *put_be16(unsigned char *p, unsigned v) {
  p[0] = v >> 8; p[1] = v;
  return p + 2;
}

/* A 16x1 uncompressed ILBM image with `planes` bitplanes, all zero. With
 * `ham`, its CAMG chunk sets the HAM view mode; with `cmap`, it carries a
 * 16-colour palette. Returns the file's length. */
static size_t make_lbm(unsigned char *buf, unsigned planes, int ham,
                       int cmap) {
  unsigned char *p = buf;
  memcpy(p, "FORM", 4); p += 4;
  unsigned char *form_size = p; p += 4;
  memcpy(p, "ILBM", 4); p += 4;
  memcpy(p, "BMHD", 4); p = put_be32(p + 4, 20);
  p = put_be16(p, 16); p = put_be16(p, 1);          /* w, h */
  p = put_be16(p, 0); p = put_be16(p, 0);           /* x, y */
  *p++ = planes; *p++ = 0; *p++ = 0; *p++ = 0;      /* planes, mask, comp, pad */
  p = put_be16(p, 0); *p++ = 1; *p++ = 1;           /* tcolor, aspect */
  p = put_be16(p, 16); p = put_be16(p, 1);          /* page size */
  memcpy(p, "CAMG", 4); p = put_be32(p + 4, 4);
  p = put_be32(p, ham ? 0x0800 : 0);
  if (cmap) {
    memcpy(p, "CMAP", 4); p = put_be32(p + 4, 48);
    memset(p, 0x80, 48); p += 48;
  }
  memcpy(p, "BODY", 4); p = put_be32(p + 4, planes * 2);
  memset(p, 0, planes * 2); p += planes * 2;
  put_be32(form_size, (unsigned)(p - buf - 8));
  return (size_t)(p - buf);
}

static int lbm_loads(unsigned planes, int ham, int cmap) {
  static unsigned char buf[512];
  size_t len = make_lbm(buf, planes, ham, cmap);
  SDL_RWops *rw = SDL_RWFromConstMem(buf, (int)len);
  if (rw == NULL || !IMG_isLBM(rw)) {
    if (rw != NULL) SDL_RWclose(rw);
    return -1;
  }
  SDL_Surface *image = IMG_LoadTyped_RW(rw, 1, "LBM");
  int ok = image != NULL && image->w == 16 && image->h == 1;
  SDL_FreeSurface(image);
  return ok;
}

static void check_lbm(void) {
  CHECK(lbm_loads(6, 1, 1) == 1, "load a HAM6 LBM image");
  CHECK(lbm_loads(8, 1, 1) == 1, "load a HAM8 LBM image");
  CHECK(lbm_loads(24, 0, 0) == 1, "load a 24-bitplane LBM image");
  CHECK(lbm_loads(4, 0, 1) == 1, "load a 4-bitplane LBM image");
  /* HAM needs 6 or 8 bitplanes (upstream SDL_image 7c5ff89). */
  CHECK(lbm_loads(24, 1, 1) == 0, "reject a HAM LBM image with 24 bitplanes");
  CHECK(lbm_loads(12, 1, 1) == 0, "reject a HAM LBM image with 12 bitplanes");
  CHECK(lbm_loads(12, 0, 1) == 0, "reject an LBM image with 12 bitplanes");
  /* lbm-24plane-cmap: a 24-plane image with a colour map, which is ignored
   * (as SDL3_image does). */
  fflush(stdout);
  CHECK(lbm_loads(24, 0, 1) == 1, "load lbm-24plane-cmap");
}

static int xpm_loads(const char *text) {
  SDL_RWops *rw = SDL_RWFromConstMem(text, (int)strlen(text));
  if (rw == NULL || !IMG_isXPM(rw)) {
    if (rw != NULL) SDL_RWclose(rw);
    return -1;
  }
  SDL_Surface *image = IMG_LoadTyped_RW(rw, 1, "XPM");
  int ok = image != NULL && image->w == 2 && image->h == 1;
  SDL_FreeSurface(image);
  return ok;
}

static void check_xpm(void) {
  static const char valid[] =
      "/* XPM */\nstatic char *x[] = {\n\"2 1 2 1\",\n"
      "\"a c #00FF00\",\n\"b c #0000FF\",\n\"ab\"\n};\n";
  /* The second colour line ends right after its key (upstream SDL_image
   * 0e13757 rejects such a line). */
  static const char truncated[] =
      "/* XPM */\nstatic char *x[] = {\n\"2 1 2 1\",\n"
      "\"a c #00FF00\",\n\"b\",\n\"ab\"\n};\n";
  CHECK(xpm_loads(valid) == 1, "load an XPM image");
  CHECK(xpm_loads(truncated) == 0,
        "reject an XPM image with a truncated colour line");
}

/* Encode a surface as JPEG through libjpeg and decode it again. */
static void check_jpeg(SDL_Surface *rgba) {
  SDL_RWops *out = SDL_RWFromMem(jpeg_buffer, sizeof jpeg_buffer);
  CHECK(out != NULL && IMG_SaveJPG_RW(rgba, out, 0, 90) == 0,
        "encode a JPEG");
  if (out == NULL) return;
  Sint64 len = SDL_RWtell(out);
  SDL_RWclose(out);
  SDL_RWops *in = SDL_RWFromConstMem(jpeg_buffer, (int)len);
  CHECK(in != NULL && IMG_isJPG(in), "recognise the JPEG");
  SDL_Surface *back = IMG_Load_RW(in, 1);
  CHECK(back != NULL && back->w == rgba->w && back->h == rgba->h,
        "decode the JPEG");
  SDL_FreeSurface(back);
}

static void check_image(void) {
  SDL_version compiled;
  SDL_IMAGE_VERSION(&compiled);
  print_version("SDL2_image (compiled)", &compiled);
  print_version("SDL2_image (linked)", IMG_Linked_Version());
  SDL_RWops *rw = SDL_RWFromConstMem(png_2x2, sizeof png_2x2);
  CHECK(rw != NULL && IMG_isPNG(rw), "recognise a PNG");
  SDL_Surface *image = IMG_Load_RW(rw, 1);
  CHECK(image != NULL && image->w == 2 && image->h == 2, "decode a PNG");
  if (image != NULL) {
    SDL_Surface *rgba = SDL_ConvertSurfaceFormat(image, SDL_PIXELFORMAT_RGBA32, 0);
    CHECK(rgba != NULL, "convert the image to RGBA");
    if (rgba != NULL) {
      const unsigned char *px = rgba->pixels;
      CHECK(px[0] == 255 && px[1] == 0 && px[2] == 0 && px[3] == 255,
            "the first pixel is opaque red");
      check_jpeg(rgba);
      SDL_FreeSurface(rgba);
    }
    SDL_FreeSurface(image);
  }
  check_xpm();
  check_lbm();
}

static void check_mixer(void) {
  SDL_version compiled;
  SDL_MIXER_VERSION(&compiled);
  print_version("SDL2_mixer (compiled)", &compiled);
  print_version("SDL2_mixer (linked)", Mix_Linked_Version());
  int flags = Mix_Init(MIX_INIT_OGG);
  CHECK((flags & MIX_INIT_OGG) != 0, "Mix_Init(MIX_INIT_OGG)");
  /* The recipe builds SDL2_mixer with SDL2MIXER_FLAC=OFF and MP3=OFF. */
  CHECK((Mix_Init(MIX_INIT_FLAC) & MIX_INIT_FLAC) == 0,
        "SDL2_mixer was built without FLAC, as its recipe asks");
  CHECK((Mix_Init(MIX_INIT_MP3) & MIX_INIT_MP3) == 0,
        "SDL2_mixer was built without MP3, as its recipe asks");
  CHECK(Mix_OpenAudio(44100, AUDIO_S16SYS, 2, 1024) == 0,
        "open audio (dummy audio driver)");
  /* One tenth of a second of a square wave, as a WAV file in memory. */
  enum { RATE = 44100, FRAMES = RATE / 10 };
  static unsigned char wav[44 + FRAMES * 2];
  const unsigned data_bytes = FRAMES * 2, riff_bytes = 36 + FRAMES * 2;
  memcpy(wav, "RIFF", 4);
  wav[4] = riff_bytes & 0xff; wav[5] = (riff_bytes >> 8) & 0xff;
  wav[6] = (riff_bytes >> 16) & 0xff; wav[7] = (riff_bytes >> 24) & 0xff;
  memcpy(wav + 8, "WAVEfmt ", 8);
  const unsigned char fmt[] = {16, 0, 0, 0, 1, 0, 1, 0,
                               RATE & 0xff, (RATE >> 8) & 0xff, 0, 0,
                               (RATE * 2) & 0xff, ((RATE * 2) >> 8) & 0xff,
                               ((RATE * 2) >> 16) & 0xff, 0, 2, 0, 16, 0};
  memcpy(wav + 16, fmt, sizeof fmt);
  memcpy(wav + 36, "data", 4);
  wav[40] = data_bytes & 0xff; wav[41] = (data_bytes >> 8) & 0xff;
  wav[42] = (data_bytes >> 16) & 0xff; wav[43] = 0;
  for (int i = 0; i < FRAMES; i++) {
    short s = (i / 50) % 2 ? 8000 : -8000;
    wav[44 + 2 * i] = s & 0xff;
    wav[45 + 2 * i] = (s >> 8) & 0xff;
  }
  Mix_Chunk *chunk = Mix_LoadWAV_RW(SDL_RWFromConstMem(wav, sizeof wav), 1);
  CHECK(chunk != NULL, "load a WAV chunk");
  if (chunk != NULL) {
    CHECK(Mix_PlayChannel(-1, chunk, 0) >= 0, "play the chunk");
    SDL_Delay(50);
    Mix_HaltChannel(-1);
    Mix_FreeChunk(chunk);
  }
  Mix_CloseAudio();
  Mix_Quit();
}

static void check_net(void) {
  SDL_version compiled;
  SDL_NET_VERSION(&compiled);
  print_version("SDL2_net (compiled)", &compiled);
  print_version("SDL2_net (linked)", SDLNet_Linked_Version());
  CHECK(SDLNet_Init() == 0, "SDLNet_Init");
  UDPsocket sock = SDLNet_UDP_Open(0);
  CHECK(sock != NULL, "open a UDP socket");
  if (sock != NULL) {
    IPaddress *self = SDLNet_UDP_GetPeerAddress(sock, -1);
    IPaddress to;
    CHECK(SDLNet_ResolveHost(&to, "127.0.0.1", 0) == 0, "resolve 127.0.0.1");
    if (self != NULL) {
      to.port = self->port;
      UDPpacket *out = SDLNet_AllocPacket(16), *in = SDLNet_AllocPacket(16);
      memcpy(out->data, "ping", 4);
      out->len = 4;
      out->address = to;
      CHECK(SDLNet_UDP_Send(sock, -1, out) == 1, "send a datagram to itself");
      int got = 0;
      for (int i = 0; i < 100 && got == 0; i++) {
        got = SDLNet_UDP_Recv(sock, in);
        if (got == 0) SDL_Delay(10);
      }
      CHECK(got == 1 && in->len == 4 && memcmp(in->data, "ping", 4) == 0,
            "receive the datagram");
      SDLNet_FreePacket(out);
      SDLNet_FreePacket(in);
    }
    SDLNet_UDP_Close(sock);
  }
  SDLNet_Quit();
}

/* Print every shared object this process mapped (the SDL libraries, what
 * they link and what SDL3 loaded at run time), so the caller can check that
 * each one comes from a catalog install: sdl2-compat opens SDL3 with
 * dlopen, which `ldd` does not show. */
static void print_loaded_libraries(void) {
#ifdef __linux__
  FILE *maps = fopen("/proc/self/maps", "r");
  if (maps == NULL) return;
  char line[4096], last[4096] = "";
  while (fgets(line, sizeof line, maps) != NULL) {
    char *path = strchr(line, '/');
    if (path == NULL) continue;
    path[strcspn(path, "\n")] = '\0';
    const char *base = strrchr(path, '/') + 1;
    if (strstr(base, ".so") == NULL) continue;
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
    return 1;
  }
  printf("video driver %s, audio driver %s\n", SDL_GetCurrentVideoDriver(),
         SDL_GetCurrentAudioDriver());
  check_core();
  check_ttf(argc > 1 ? argv[1] : NULL);
  check_image();
  check_mixer();
  check_net();
  print_loaded_libraries();
  SDL_Quit();
  printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
