# EFI program: writes "ret" into memory from AllocatePool(EfiLoaderData) and calls it.
        .text
        .globl efi_main
efi_main:
        push %rbx; push %r12; push %r13
        sub $48, %rsp
        mov %rdx, %rbx                  # system table
        mov 96(%rbx), %r12              # BootServices
        lea before(%rip), %rdx
        call print
        mov $2, %ecx                    # EfiLoaderData
        mov $4096, %edx
        lea 40(%rsp), %r8
        call *64(%r12)                  # AllocatePool
        mov 40(%rsp), %r13
        movb $0xc3, (%r13)
        call *%r13
        lea after(%rip), %rdx
        call print
        mov 88(%rbx), %rax              # RuntimeServices
        mov $2, %ecx                    # EfiResetShutdown
        xor %edx, %edx; xor %r8d, %r8d; xor %r9d, %r9d
        call *104(%rax)
1:      jmp 1b
print:  sub $40, %rsp
        mov 64(%rbx), %rcx              # ConOut
        call *8(%rcx)                   # OutputString
        add $40, %rsp
        ret
        .section .rodata
before: .string16 "NXTEST calling code in data memory\r\n"
after:  .string16 "NXTEST it ran: this firmware does not enforce NX\r\n"
