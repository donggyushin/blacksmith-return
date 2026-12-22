// 시험용 Godot 이 사용자의 맨 앞 앱(키보드 focus)을 가져가지 않게 합니다. DYLD_INSERT_LIBRARIES 로 시험 Godot 에만 넣습니다.
// - NSApplication 의 activate 계열을 아무것도 하지 않게 바꿉니다(앱이 스스로 앞으로 나오지 않음).
// - NOFOCUS_BEHIND=1 이면 창을 다른 앱 창들 뒤에 둡니다(orderBack). 아니면 창은 보이되 앞 앱은 그대로입니다.
// - 뒤에 둔 창은 늘 "보인다"고 알려 줍니다. Godot 은 완전히 가려진 창의 그리기를 건너뛰어, 사진과 영상이 검게 저장되기 때문입니다.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

static BOOL pass = NO;
static void (*orig_activate_flag)(id, SEL, BOOL);
static void (*orig_activate)(id, SEL);
static BOOL (*orig_activate_options)(id, SEL, NSUInteger);
static void note(const char *what) {
  if (getenv("NOFOCUS_LOG")) fprintf(stderr, "nofocus: %s %s\n", pass ? "부름" : "막음", what);
}
static void no_activate_flag(id self, SEL _cmd, BOOL flag) {
  note("activateIgnoringOtherApps:");
  if (pass) orig_activate_flag(self, _cmd, flag);
}
static void no_activate(id self, SEL _cmd) {
  note("activate");
  if (pass) orig_activate(self, _cmd);
}
static BOOL no_activate_options(id self, SEL _cmd, NSUInteger options) {
  note("NSRunningApplication activateWithOptions:");
  return pass ? orig_activate_options(self, _cmd, options) : NO;
}
static BOOL behind = NO;
static void (*orig_make_key_and_order_front)(id, SEL, id);
static void (*orig_order_front)(id, SEL, id);

static void place(NSWindow *w, id sender) {
  if (pass) {
    orig_order_front(w, @selector(orderFront:), sender);
  } else if (behind) {
    [w orderBack:sender];
  } else {
    orig_order_front(w, @selector(orderFront:), sender);
  }
}
static void my_make_key_and_order_front(id self, SEL _cmd, id sender) {
  place((NSWindow *)self, sender);
  [(NSWindow *)self makeKeyWindow];
}
static void my_order_front(id self, SEL _cmd, id sender) { place((NSWindow *)self, sender); }
static void my_order_front_regardless(id self, SEL _cmd) { place((NSWindow *)self, nil); }

static NSWindowOcclusionState always_visible(id self, SEL _cmd) { return NSWindowOcclusionStateVisible; }

static void swap(Class c, SEL sel, IMP imp, IMP *orig) {
  Method m = class_getInstanceMethod(c, sel);
  if (m == NULL) return;
  IMP old = method_setImplementation(m, imp);
  if (orig) *orig = old;
}

__attribute__((constructor)) static void nofocus_init(void) {
  const char *b = getenv("NOFOCUS_BEHIND");
  behind = b != NULL && b[0] == '1';
  const char *p = getenv("NOFOCUS_PASS");
  pass = p != NULL && p[0] == '1';
  Class app = [NSApplication class];
  swap(app, @selector(activateIgnoringOtherApps:), (IMP)no_activate_flag, (IMP *)&orig_activate_flag);
  swap(app, @selector(activate), (IMP)no_activate, (IMP *)&orig_activate);
  swap([NSRunningApplication class], @selector(activateWithOptions:), (IMP)no_activate_options, (IMP *)&orig_activate_options);
  swap([NSWindow class], @selector(makeKeyAndOrderFront:), (IMP)my_make_key_and_order_front, (IMP *)&orig_make_key_and_order_front);
  swap([NSWindow class], @selector(orderFront:), (IMP)my_order_front, (IMP *)&orig_order_front);
  swap([NSWindow class], @selector(orderFrontRegardless), (IMP)my_order_front_regardless, NULL);
  if (behind) swap([NSWindow class], @selector(occlusionState), (IMP)always_visible, NULL);
  fprintf(stderr, "nofocus: 앞 앱을 가져가지 않음%s\n", behind ? " (창은 뒤에)" : "");
}
