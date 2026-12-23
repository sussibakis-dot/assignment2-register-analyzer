default rel
global main

section .data
    value_a   dq 100
    value_b   dq 250
    value_c   dq 500
    byte_data db 0x3A
    word_data dw 0x1234

section .text
main:
    push rbx                 ; Restore the caller's RBX before returning
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al, [byte_data]
    mov dx, [word_data]

    mov rax, 0x123456789ABCDEF0
    mov al, 0x55             ; Replace one byte
    mov ax, 0x1122           ; Replace two bytes
    mov eax, 0xAABBCCDD      ; Clear the upper 32 bits

    pop rbx
    xor eax, eax             ; Return success
    ret
