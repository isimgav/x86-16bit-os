[BITS 16]   ; 16 bit real mode asm
[org 0x7C00]

start:
    xor ax, ax  ; zeroing out ax (ax=0)
    mov ds, ax  ; data sector
    mov es, ax  ; extra sector
    
    ; initialize stack
    mov ax, 0x9000  ; base of stack segment
    mov ss, ax      ; pointing to base address
    mov sp, 0xFFFF  ; stack pointer looking at top
    
    ; save the boot drive number
    mov [BOOT_DRIVE], dl
    
    ; say hello from bootloader
    mov si, helloMessage
    call print_char ; print hello message
    
    ; load kernel
    mov ah, 0x02    ; read sectors
    mov al, 8       ; number of sectors
    mov ch, 0       ; cylinder
    mov cl, 2       ; sector (starts at 1)
    mov dh, 0       ; head
    mov dl, [BOOT_DRIVE]    ; passes to kernel
    mov bx, 0x1000  ; kernel address in memory
    int 0x13        ; BIOS disk interrupt
    
    jc disk_error   ; kernel load error handling
    jmp 0x0000:0x1000   ; jump to kernel
    
disk_error:
    mov si, errorMessage
    call print_char
    cli     ; clears interrupts
    hlt     ; stops the CPU
    
print_char:
.next_char:
    lodsb   ; loads one char
    or al, al   ; sees if end of string has been reached
    jz .done    ; if end of string, finish operation
    mov ah, 0x0E    ; print mode
    int 0x10    ; BIOS print interrupt
    jmp .next_char  ; loop again
.done:
    ret     ; return to address where print_char was called


BOOT_DRIVE: db 0
; 13 and 10 make newline and 0 signifies end of text
helloMessage db 'Hello from the bootloader', 13, 10, 0
errorMessage db 'Error loading kernel', 0

times (510 - ($ - $$)) db 0   ; 512 byte padding

; little endian
dw 0xAA55
