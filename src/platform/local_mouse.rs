//! sinosDesk: the person at the controlled computer has priority over the remote mouse.

use hbb_common::{get_time, log};
use std::sync::{
    atomic::{AtomicBool, AtomicI64, Ordering},
    Once,
};
use winapi::{
    ctypes::c_int,
    shared::minwindef::{LPARAM, LRESULT, WPARAM},
    um::{libloaderapi::GetModuleHandleA, winuser::*},
};

/// How long the remote mouse stays blocked after the local mouse stops.
const HOLD_MS: i64 = 2_000;

static LAST_LOCAL_MS: AtomicI64 = AtomicI64::new(0);
static START: Once = Once::new();
static INPUT_BLOCKED: AtomicBool = AtomicBool::new(false);

/// Whether the local mouse was used recently. Starts watching on the first call.
pub fn is_busy() -> bool {
    START.call_once(|| {
        std::thread::spawn(watch);
    });
    !INPUT_BLOCKED.load(Ordering::Relaxed)
        && get_time() - LAST_LOCAL_MS.load(Ordering::Relaxed) < HOLD_MS
}

/// While the remote side has blocked the local input, the local mouse has no priority.
pub fn set_input_blocked(blocked: bool) {
    INPUT_BLOCKED.store(blocked, Ordering::Relaxed);
}

unsafe extern "system" fn on_mouse(code: c_int, w_param: WPARAM, l_param: LPARAM) -> LRESULT {
    if code == HC_ACTION {
        let info = &*(l_param as *const MSLLHOOKSTRUCT);
        // Input sent by software, including the remote side's, is flagged as injected.
        if info.flags & LLMHF_INJECTED == 0 {
            LAST_LOCAL_MS.store(get_time(), Ordering::Relaxed);
        }
    }
    CallNextHookEx(std::ptr::null_mut(), code, w_param, l_param)
}

/// A low level hook is only called while its thread is pumping messages.
fn watch() {
    unsafe {
        let module = GetModuleHandleA(std::ptr::null());
        if SetWindowsHookExA(WH_MOUSE_LL, Some(on_mouse), module, 0).is_null() {
            log::error!(
                "Failed to watch the local mouse: {}",
                std::io::Error::last_os_error()
            );
            return;
        }
        let mut msg: MSG = std::mem::zeroed();
        while GetMessageA(&mut msg, std::ptr::null_mut(), 0, 0) > 0 {}
    }
}
