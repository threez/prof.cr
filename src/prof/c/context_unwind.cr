# Stack capture that starts from the ucontext_t a signal handler receives,
# FreeBSD/x86_64 only.
#
# Calling backtrace(3) / _Unwind_Backtrace from inside a handler requires the
# unwinder to step through the kernel's signal trampoline (in the vdso). On
# FreeBSD 15.2 the base system's libunwind rejects the trampoline's unwind info
# ("malformed DW_CFA_offset_extended_sf DWARF unwind, reg too big") and stops
# there, so a sample never contains any frame of the interrupted code.
#
# `unwind` avoids the trampoline: it calls _Unwind_Backtrace while its own CFI
# declares that the caller's registers are the ones saved in *ucontext*. The
# unwinder therefore steps from `unwind` directly into the interrupted function.
# (A frame-pointer walk is not an option, Crystal omits frame pointers here.)
{% if flag?(:freebsd) && flag?(:x86_64) %}
  module Prof
    # :nodoc:
    module ContextUnwind
      # offsetof(ucontext_t, uc_mcontext.mc_rip)
      RIP_OFFSET = 176

      # The interrupted program counter stored in *ucontext*.
      #
      # The unwinder takes every PC it steps to for a return address and applies
      # the unwind rules of the instruction before it. For an interrupted PC
      # that is wrong whenever the preceding instruction moved the stack pointer
      # (e.g. at the `ret` of `pop; ret`), so callers of `unwind` must increment
      # this beforehand and decrement it again before the handler returns.
      def self.pc(ucontext : Void*) : UInt64*
        (ucontext.as(UInt8*) + RIP_OFFSET).as(UInt64*)
      end

      # The .cfi_offset values are offsetof(ucontext_t, uc_mcontext.mc_<reg>)
      # from <sys/_ucontext.h> and <x86/ucontext.h>; that layout is kernel ABI.
      #
      # The CFA is based on %rbx, which is callee-saved and so is recovered by
      # the unwinder. %r12 keeps the original stack pointer; the 128 bytes
      # skipped below it are the red zone, which LLVM may be using.
      @[NoInline]
      def self.unwind(callback : LibUnwind::Context, Void* -> LibUnwind::ReasonCode, ucontext : Void*) : Nil
        clobbered = uninitialized Void* # %rdi is an input, so it cannot be a plain clobber
        asm("
          movq %rsp, %r12
          leaq -128(%rsp), %rsp
          andq $$-16, %rsp
          .cfi_remember_state
          .cfi_def_cfa %rbx, 0
          .cfi_offset %rdi, 24
          .cfi_offset %rsi, 32
          .cfi_offset %rdx, 40
          .cfi_offset %rcx, 48
          .cfi_offset %r8, 56
          .cfi_offset %r9, 64
          .cfi_offset %rax, 72
          .cfi_offset %rbx, 80
          .cfi_offset %rbp, 88
          .cfi_offset %r10, 96
          .cfi_offset %r11, 104
          .cfi_offset %r12, 112
          .cfi_offset %r13, 120
          .cfi_offset %r14, 128
          .cfi_offset %r15, 136
          .cfi_offset %rip, 176
          .cfi_offset %rsp, 200
          xorl %esi, %esi
          callq _Unwind_Backtrace@PLT
          nop
          .cfi_restore_state
          movq %r12, %rsp
          "
                : "={rdi}"(clobbered)
                : "{rdi}"(callback.pointer), "{rbx}"(ucontext)
                : "rax", "rcx", "rdx", "rsi", "r8", "r9", "r10", "r11", "r12",
                  "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7",
                  "xmm8", "xmm9", "xmm10", "xmm11", "xmm12", "xmm13", "xmm14", "xmm15",
                  "cc", "memory"
                : "volatile")
      end
    end
  end
{% end %}
