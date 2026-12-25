/* Capture emulator output at the same benchmark iteration on both renderers.
   No input to the emulated game; the benchmark supplies movement and fire. */
#include <SDL.h>
#include <dlfcn.h>
#include <stdlib.h>
static int poll_scene(SDL_Event *event) {
    static unsigned char *mem;
    static int idx, up;
    static const int frames[] = {4,9,15,20,26,34,41,49,56};
    if (!mem) mem = dlsym(RTLD_DEFAULT,"MEMORY_mem");
    SDL_PumpEvents();
    if (SDL_PeepEvents(event,1,SDL_GETEVENT,SDL_FIRSTEVENT,SDL_LASTEVENT)>0) return 1;
    if (!mem || mem[0x1f68]!=0xee || mem[0x1f69]!=0x90 || mem[0x1f6a]!=0x1f || idx>=9) return 0;
    if (mem[0x1f90]<frames[idx]+up) return 0;
    SDL_zero(*event);
    event->type=up ? SDL_KEYUP : SDL_KEYDOWN;
    event->key.keysym.sym=SDLK_F10;
    event->key.keysym.scancode=SDL_SCANCODE_F10;
    event->key.state=up ? SDL_RELEASED : SDL_PRESSED;
    if (up) idx++;
    up=!up;
    return 1;
}
#ifdef __APPLE__
__attribute__((used)) static const struct { const void *replacement,*original; } interpose[]
    __attribute__((section("__DATA,__interpose"))) = {{(const void*)poll_scene,(const void*)SDL_PollEvent}};
#else
int SDL_PollEvent(SDL_Event *event) {return poll_scene(event);}
#endif
