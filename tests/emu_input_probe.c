/* SDL input probe for Atari800. Loaded into the emulator only during tests. */
#include <SDL.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Atari800 caches this pointer and samples it when emulating a joystick. */
static Uint8 keyboard_state[SDL_NUM_SCANCODES];
static const Uint8 *probe_keyboard_state(int *count) {
    if (count) *count = SDL_NUM_SCANCODES;
    return keyboard_state;
}

static unsigned short address(const char *name) {
    char key[64];
    snprintf(key, sizeof(key), "WALKER_%s", name);
    const char *value = getenv(key);
    if (!value) { fprintf(stderr, "missing %s\n", key); exit(2); }
    return (unsigned short)strtol(value, NULL, 16);
}

static int probe_poll(SDL_Event *event) {
    static unsigned char *mem;
    static unsigned previous = ~0u, tick, step;
    static int ready, pending;
    static FILE *out;
    static const unsigned at[] = {
        5,35, 45,75, 85,115, 125,155, 165,195, 205,235, 245,275,
        285,315, 325,355, 365,395, 405,435
    };
    static const SDL_Keycode key[] = {
        SDLK_z,SDLK_z, SDLK_x,SDLK_x, SDLK_SPACE,SDLK_SPACE,
        SDLK_j,SDLK_j, SDLK_l,SDLK_l, SDLK_i,SDLK_i, SDLK_k,SDLK_k,
        SDLK_LEFT,SDLK_LEFT, SDLK_RIGHT,SDLK_RIGHT,
        SDLK_UP,SDLK_UP, SDLK_DOWN,SDLK_DOWN
    };
    static const unsigned joy_at[] = {165,195, 205,235};
    static const SDL_Keycode joy_key[] = {SDLK_z,SDLK_z, SDLK_x,SDLK_x};
    static const unsigned capture_at[] = {2,3, 5,35, 45,75, 80,81, 90,91};
    static const SDL_Keycode capture_key[] = {SDLK_F10,SDLK_F10, SDLK_z,SDLK_z,
        SDLK_SPACE,SDLK_SPACE, SDLK_F10,SDLK_F10, SDLK_F10,SDLK_F10};
    if (!mem) {
        mem = dlsym(RTLD_DEFAULT, "MEMORY_mem");
        if (!mem) { fprintf(stderr, "atari800 does not export MEMORY_mem\n"); exit(2); }
        out = fopen(getenv("WALKER_TRACE"), "w");
        if (!out) { perror("WALKER_TRACE"); exit(2); }
        fprintf(out, "tick,frame,wx,cx,cy,heat,shots,scroll,state\n");
    }
    SDL_PumpEvents();
    if (SDL_PeepEvents(event, 1, SDL_GETEVENT, SDL_FIRSTEVENT, SDL_LASTEVENT) > 0) return 1;
    unsigned clock = (mem[0x12] << 16) | (mem[0x13] << 8) | mem[0x14];
    unsigned row_table = address("ROWS");
    if (!ready && mem[row_table] == 0 && mem[row_table+1] == 0xA0 &&
        mem[address("FRAME")] >= 4 && mem[address("WX")] >= 88 && mem[address("WX")] <= 136) {
        ready = 1;
        previous = clock;
        if (getenv("WALKER_DENSE")) {
            static const char *names[] = {"SOLACT","SOLX","SOLCD","TANKACT","TANKX",
                "TANKHP","TANKCD","SNACT","SNX","SNY","SNCD"};
            static const unsigned char values[][6] = {
                {1,1,0,0,0,0}, {8,24,40,56,72,88}, {25,35,45,55,65,75},
                {1,1}, {8,28}, {4,4}, {55,85}, {1,1}, {44,76}, {68,68}, {75,110}
            };
            for (int i = 0; i < 11; i++)
                for (int j = 0; j < (i < 3 ? 6 : 2); j++) mem[address(names[i])+j] = values[i][j];
        }
    }
    if (!ready) return 0;
    if (clock != previous) {
        previous = clock;
        tick++;
        unsigned shot = address("SHOTS");
        fprintf(out, "%u,%u,%u,%u,%u,%u,%u,%u,%u\n", tick, mem[address("FRAME")],
                mem[address("WX")], mem[address("CX")], mem[address("CY")], mem[address("HEAT")],
                mem[shot] + mem[shot+1] + mem[shot+2], mem[address("SCROLL")], mem[address("STATE")]);
        fflush(out);
    }
    if (getenv("WALKER_JOYSTICK")) {
        memset(keyboard_state, 0, sizeof(keyboard_state));
        if (tick >= 5 && tick < 35) keyboard_state[SDL_SCANCODE_LEFT] = 1;
        if (tick >= 45 && tick < 75) keyboard_state[SDL_SCANCODE_RIGHT] = 1;
        if (tick >= 85 && tick < 115) keyboard_state[SDL_SCANCODE_UP] = 1;
        if (tick >= 125 && tick < 155) keyboard_state[SDL_SCANCODE_DOWN] = 1;
        if ((tick >= 165 && tick < 195) || (tick >= 205 && tick < 235))
            keyboard_state[SDL_SCANCODE_RCTRL] = 1;
    }
    /* Atari800 SDL2 consumes TEXTINPUT in a later host frame than KEYDOWN. */
    if (pending) {
        SDL_zero(*event);
        event->type = SDL_TEXTINPUT;
        event->text.text[0] = (char)pending;
        pending = 0;
        return 1;
    }
    const unsigned *schedule = at;
    const SDL_Keycode *keys = key;
    unsigned events = sizeof(at)/sizeof(at[0]);
    if (getenv("WALKER_JOYSTICK")) {
        schedule = joy_at; keys = joy_key; events = sizeof(joy_at)/sizeof(joy_at[0]);
    }
    if (getenv("WALKER_CAPTURE")) {
        schedule = capture_at; keys = capture_key; events = sizeof(capture_at)/sizeof(capture_at[0]);
    }
    if (step < events && tick >= schedule[step]) {
        SDL_zero(*event);
        event->type = (step & 1) ? SDL_KEYUP : SDL_KEYDOWN;
        event->key.keysym.sym = keys[step];
        event->key.keysym.scancode = SDL_GetScancodeFromKey(keys[step]);
        event->key.state = (step & 1) ? SDL_RELEASED : SDL_PRESSED;
        if (!(step & 1) && keys[step] >= SDLK_a && keys[step] <= SDLK_z) pending = keys[step];
        step++;
        return 1;
    }
    if (tick > (getenv("WALKER_CAPTURE") ? 100u : 450u)) {
        fclose(out); event->type = SDL_QUIT; return 1;
    }
    return 0;
}

#ifdef __APPLE__
__attribute__((used)) static const struct { const void *replacement, *original; } interpose[]
    __attribute__((section("__DATA,__interpose"))) = {
        {(const void*)probe_poll, (const void*)SDL_PollEvent},
        {(const void*)probe_keyboard_state, (const void*)SDL_GetKeyboardState}
    };
#else
int SDL_PollEvent(SDL_Event *event) { return probe_poll(event); }
const Uint8 *SDL_GetKeyboardState(int *count) { return probe_keyboard_state(count); }
#endif
