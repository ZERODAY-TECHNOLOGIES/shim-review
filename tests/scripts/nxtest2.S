# EFI program for shim to load: calls a "ret" that lies in its own writable .data section. It runs only where
# nobody marks the image's data sections non-executable.
        .text
        .globl efi_main
efi_main:
        push %rbx
        sub $48, %rsp
        mov %rdx, %rbx
        lea before(%rip), %rdx
        call print
        lea code(%rip), %rax
        call *%rax
        lea after(%rip), %rdx
        call print
        mov 88(%rbx), %rax
        mov $2, %ecx
        xor %edx, %edx; xor %r8d, %r8d; xor %r9d, %r9d
        call *104(%rax)
1:      jmp 1b
print:  sub $40, %rsp
        mov 64(%rbx), %rcx
        call *8(%rcx)
        add $40, %rsp
        ret
        .data
code:   .byte 0xc3
        .balign 512
        .section .rodata
before: .string16 "NXTEST calling code in the image's data section\r\n"
after:  .string16 "NXTEST it ran: the image's data is executable here\r\n"
        .section .sbat,"a"
        .ascii "sbat,1,SBAT Version,sbat,1,https://github.com/rhboot/shim/blob/main/SBAT.md\nnxtest,1,test,nxtest,1,none\n"
