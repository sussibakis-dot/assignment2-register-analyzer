default rel
global main

section .data
    value_a   dq 100
    value_b   dq 250
    value_c   dq 500
    numbers   dq 10, 20, 30, 40, 50
    byte_data db 0x3A
    word_data dw 0x1234
    bit_a     db 0x3C
    bit_b     db 0x0F

section .bss
    direct   resq 1
    indirect resq 1
    second   resq 1
    third    resq 1
    fifth    resq 1
    and_result resb 1
    or_result  resb 1
    xor_result resb 1
    not_result resb 1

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

    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234

    mov rax, [numbers]       ; Direct label
    mov [direct], rax
    lea rbx, [numbers]       ; Base address
    mov rax, [rbx]
    mov [indirect], rax
    mov rcx, 2
    mov rax, [rbx + 8]       ; Element 1
    mov [second], rax
    mov rax, [rbx + rcx*8]   ; Element 2
    mov [third], rax
    mov rax, [rbx + rcx*8 + 16] ; Element 4
    mov [fifth], rax

    mov rax, 25
    sub rax, 25              ; Zero
    mov ax, 3
    sub ax, 5                ; Borrow and sign
    mov al, 127
    add al, 1                ; Signed overflow

    mov al, [bit_a]
    and al, [bit_b]
    mov [and_result], al
    mov al, [bit_a]
    or al, [bit_b]
    mov [or_result], al
    mov al, [bit_a]
    xor al, [bit_b]
    mov [xor_result], al
    mov al, [bit_a]
    not al
    mov [not_result], al

    pop rbx
    xor eax, eax             ; Return success
    ret
