[BITS 16]
[org 0x1000]    ; kernel address


; ************************* KERNEL SETUP ****************************

start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    
    mov [BOOT_DRIVE], dl
    mov si, message
    call print_kernel_message
.again:
    mov si, selectionPrompt
    call print_kernel_message
    call get_key
    call echo_char
    mov si, newline
    xor ah, ah
    push ax
    call print_kernel_message
    pop ax
    cmp byte al, 's'
    je load_shell
    cmp byte al, 'e'
    je exit
    mov si, improperInput
    call print_kernel_message
    jmp .again

; ********************************************************************


                
; ******************************** MAIN LOOP ***************************************                                
                                                                
load_shell:
    mov si, loadingShellMessage
    call print_kernel_message
    mov si, initializedMessage
    call print_kernel_message
.prompt:
    mov si, shellPrompt
    call print_kernel_message
    call getinput
    call parseinput

; **********************************************************************************



; ******************************* WORKING WITH SHELL INPUT **********************************        
            
getinput:
    mov si, shellInputBuffer
    mov cx, 0
.read_loop:
    call get_key
    cmp al, 0x0D
    je .done
    cmp al, 0x08
    je .handle_backspace
    cmp cx, 30
    jge .read_loop
    mov [si], al
    inc si
    inc cx
    call echo_char
    jmp .read_loop
.handle_backspace:
    jcxz .read_loop
    dec si
    dec cx
    mov al, 0x08
    call echo_char
    mov al, ' '
    call echo_char
    mov al, 0x08
    call echo_char
    jmp .read_loop
.done:
    mov byte [si], 0
    ret
    
parseinput:
    mov si, shellInputBuffer
.skip_leading_spaces:
    cmp byte [si], 0        ; Guard against empty line
    je invalid_input_handler.reset
    cmp byte [si], ' '
    jne .cmd_parse
    inc si
    jmp .skip_leading_spaces
.cmd_parse:
    mov bx, si              ; BX = Start of command string
.find_cmd_end:
    cmp byte [si], 0        ; End of input?
    je .no_attributes       ; Jump to comparison logic
    cmp byte [si], ' '      ; Space found?
    je .mark_cmd_end
    inc si
    jmp .find_cmd_end
.mark_cmd_end:
    mov byte [si], 0        ; Terminate command string
    inc si                  ; Move to next char for attributes
.skip_spaces_before_att:
    cmp byte [si], 0        ; If we hit null, no attributes exist
    je .no_attributes
    cmp byte [si], ' '      ; Skip extra spaces between cmd and arg
    jne .mark_att_start
    inc si
    jmp .skip_spaces_before_att
.mark_att_start:
    mov dx, si              ; DX = Start of argument string
    jmp .check_valid_cmd
.no_attributes:
    mov dx, 0               ; Set DX to 0 so you know there's no arg
.check_valid_cmd:
    mov si, bx              ; SI points to command
    mov di, cmd_exit
    jmp compare_exit

; *********************************************************************************************    

                

; **************************** RESET HANDLERS **********************************
                                                                
invalid_input_handler:
    mov si, newline
    call print_kernel_message
    mov si, commandNotRecognized
    call print_kernel_message
.reset:
    call reset_buffer
    call reset_first_att_buffer
    call reset_second_att_buffer
    xor dx, dx
    xor cx, cx
    xor bx, bx
    jmp load_shell.prompt
    
reset_buffer:
    mov di, shellInputBuffer ; Point DI to our buffer
    mov al, 0                ; The value we want to fill (zero)
    mov cx, 32               ; How many bytes to fill
    cld                      ; Clear Direction Flag (ensure DI increments)
    rep stosb                ; Repeat "store AL at ES:DI" CX times
    ret

reset_first_att_buffer:
    mov di, firstAttributeBuffer ; Point DI to our buffer
    mov al, 0                ; The value we want to fill (zero)
    mov cx, 32               ; How many bytes to fill
    cld                      ; Clear Direction Flag (ensure DI increments)
    rep stosb                ; Repeat "store AL at ES:DI" CX times
    ret

reset_second_att_buffer:
    mov di, secondAttributeBuffer ; Point DI to our buffer
    mov al, 0                ; The value we want to fill (zero)
    mov cx, 32               ; How many bytes to fill
    cld                      ; Clear Direction Flag (ensure DI increments)
    rep stosb                ; Repeat "store AL at ES:DI" CX times
    ret    

; ******************************************************************************


    
; ********************************* COMMAND FUNCTIONALITIES ***********************************      
conversion_handler:
.string_to_int:
    xor ax, ax
.str_loop:
    xor bx, bx
    mov bl, [si]
    cmp bl, 0
    je .str_done
    cmp bl, ' '
    je .str_done
    sub bl, '0' ; this is the way to convert the ASCII character to raw number
    mov cx, 10 ; for multiplication
    xor dx, dx 
    mul cx
    xor bh, bh
    add ax, bx
    inc si
    jmp .str_loop
.str_done:
    ret
.int_to_string:
    xor cx, cx
    mov bx, 10
.div_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne .div_loop
.copy_loop:
    pop dx
    add dl, '0'
    mov [di], dl
    inc di 
    loop .copy_loop
    mov byte [di], 0
    ret

math_att_parse_handler:
.copy_first_att:
    cmp cx, 20;
    je .att_too_long;
    cmp byte [si], ' ';
    je .done_copying_first_att;
    jmp .copy_first_att_body;
.copy_first_att_body:
    cmp byte [si], '0';
    jb .not_a_number;
    cmp byte [si], '9';
    ja .not_a_number;
    mov al, [si]    
    mov [di], al
    inc si;
    inc di;
    inc cx;
    jmp .copy_first_att;
.done_copying_first_att:
    mov byte [di], 0;
    inc si;
    mov di, secondAttributeBuffer;
    xor cx, cx;
.copy_second_att:
    cmp cx, 0
    jne .continue        ; if cx != 0 skip the check
    cmp byte [si], 0
    je .no_att_given    ; if both conditions are true → jump
.continue:
    cmp cx, 20
    je .att_too_long;
    cmp byte [si], ' ';
    cmp byte [si], 0;
    je .done_copying_second_att;
    jmp .copy_second_att_body;
.copy_second_att_body:
    cmp byte [si], '0';
    jb .not_a_number;
    cmp byte [si], '9';
    ja .not_a_number;
    mov al, [si]    
    mov [di], al
    inc si;
    inc di;
    inc cx;
    jmp .copy_second_att;
.done_copying_second_att:
    xor cx, cx
    mov byte [di], 0;
    mov cl, 0
    ret
.not_a_number:
    xor cx, cx
    mov si, newline
    call print_kernel_message
    mov si, notAValidNumber
    call print_kernel_message
    mov cl, 1
    ret
.no_att_given:
    xor cx, cx
    mov si, newline
    call print_kernel_message
    mov si, notAttributeGiven
    call print_kernel_message
    mov cl, 1
    ret
.att_too_long:
    xor cx, cx
    mov si, newline
    call print_kernel_message
    mov si, echoAttTooLong
    call print_kernel_message
    mov cl, 1
    ret

is_add:
    xor cx, cx
    mov si, dx;
    mov di, firstAttributeBuffer;
    call math_att_parse_handler
    cmp cl, 0
    jne invalid_input_handler.reset

.do_add:
    mov si, firstAttributeBuffer
    call conversion_handler.string_to_int
    push ax
    mov si, secondAttributeBuffer
    call conversion_handler.string_to_int
    mov bx, ax
    pop ax
    add ax, bx
    mov di, resultBuffer
    call conversion_handler.int_to_string
    mov si, newline
    call print_kernel_message
    mov si, resultBuffer
    call print_kernel_message
    jmp invalid_input_handler.reset

is_sub:
    xor cx, cx
    mov si, dx;
    mov di, firstAttributeBuffer;
    call math_att_parse_handler
    cmp cl, 0
    jne invalid_input_handler.reset

.do_sub:
    mov si, firstAttributeBuffer
    call conversion_handler.string_to_int
    push ax
    mov si, secondAttributeBuffer
    call conversion_handler.string_to_int
    mov bx, ax
    pop ax
    sub ax, bx
    mov di, resultBuffer
    call conversion_handler.int_to_string
    mov si, newline
    call print_kernel_message
    mov si, resultBuffer
    call print_kernel_message
    jmp invalid_input_handler.reset

is_mul:
    xor cx, cx
    mov si, dx;
    mov di, firstAttributeBuffer;
    call math_att_parse_handler
    cmp cl, 0
    jne invalid_input_handler.reset

.do_mul:
    mov si, firstAttributeBuffer
    call conversion_handler.string_to_int
    push ax
    mov si, secondAttributeBuffer
    call conversion_handler.string_to_int
    mov bx, ax
    pop ax
    mul ax, bx
    mov di, resultBuffer
    call conversion_handler.int_to_string
    mov si, newline
    call print_kernel_message
    mov si, resultBuffer
    call print_kernel_message
    jmp invalid_input_handler.reset

is_exp:
    xor cx, cx
    mov si, dx;
    mov di, firstAttributeBuffer;
    call math_att_parse_handler
    cmp cl, 0
    jne invalid_input_handler.reset

.do_exp:
    mov si, firstAttributeBuffer
    call conversion_handler.string_to_int
    mov bx, ax; base
    push ax
    mov si, secondAttributeBuffer
    call conversion_handler.string_to_int
    mov cx, ax; exponent
    pop bx; base
    cmp cx, 0; handling in case of exponent being 0
    je .exp_is_zero
    mov ax, 1 ; result
.exp_loop:
    mul bx
    dec cx
    jnz .exp_loop
    jmp .exp_done
.exp_is_zero:
    mov ax, 1
.exp_done:
    mov di, resultBuffer
    call conversion_handler.int_to_string
    mov si, newline
    call print_kernel_message
    mov si, resultBuffer
    call print_kernel_message
    jmp invalid_input_handler.reset


is_help:
    mov si, newline
    call print_kernel_message
    mov si, help_message
    call print_kernel_message
    mov si, newline
    call print_kernel_message
    jmp invalid_input_handler.reset

is_clear:
    call clear_screen
    jmp invalid_input_handler.reset

is_echo:
    xor ax, ax
    xor cx, cx
    cmp dx, 0
    je .no_att_given
    mov si, dx
    cmp byte [si], '"'
    je .move_to_buffer
    jmp .missing_starting_quote
.missing_starting_quote:
    mov si, newline
    call print_kernel_message
    mov si, echoNoStartingQuote
    call print_kernel_message
    jmp .done
.move_to_buffer:
    inc si
    mov di, firstAttributeBuffer
.loop:
    cmp cx, 20
    je .att_too_long
    cmp byte [si], '"'
    je .echo_to_screen
    mov al, [si]    ; Load byte from SI into AL
    mov [di], al    ; Store byte from AL into DI
    inc si
    inc di
    inc cx
    jmp .loop
.att_too_long:
    mov si, newline
    call print_kernel_message
    mov si, echoAttTooLong
    call print_kernel_message
    jmp .done
.echo_to_screen:
    mov si, newline
    call print_kernel_message
    mov si, firstAttributeBuffer
    call print_kernel_message
    jmp .done
.no_att_given:
    mov si, newline
    call print_kernel_message
    mov si, noEchoAttGiven
    call print_kernel_message
.done:
    jmp invalid_input_handler.reset        
    
    
    mov si, newline
    call print_kernel_message   ; TESTIN!!!
    mov si, cmd_echo
    call print_kernel_message
    mov si, newline
    call print_kernel_message
    jmp invalid_input_handler.reset
    
is_maloc:
    mov si, newline
    call print_kernel_message   ; TESTIN!!!
    mov si, cmd_maloc
    call print_kernel_message
    mov si, newline
    call print_kernel_message
    jmp invalid_input_handler.reset

is_daloc:
    mov si, newline
    call print_kernel_message   ; TESTIN!!!
    mov si, cmd_daloc
    call print_kernel_message
    mov si, newline
    call print_kernel_message
    jmp invalid_input_handler.reset

is_sdmtbl:
    mov si, newline
    call print_kernel_message   ; TESTIN!!!
    mov si, cmd_sdmtbl
    call print_kernel_message
    mov si, newline
    call print_kernel_message
    jmp invalid_input_handler.reset

clear_screen:
    mov ah, 06h    ; Scroll up function
    mov al, 0      ; AL = 0 means clear the entire window
    mov bh, 07h    ; Attribute: Light Gray (07h) on Black (00h)
    mov ch, 0      ; Upper left row
    mov cl, 0      ; Upper left column
    mov dh, 24     ; Lower right row (usually 24 for 80x25 text mode)
    mov dl, 79     ; Lower right column (usually 79)
    int 10h        ; Call BIOS video interrupt
    
    ; Important: After clearing, the cursor stays where it was.
    ; You usually want to reset it to 0,0 (top left).
    mov ah, 02h    ; Set cursor position function
    mov bh, 0      ; Page number
    mov dx, 0      ; DH = row 0, DL = column 0
    int 10h
    ret

; ****************************************************************************************************



; ******************************** USER IMPUT PARSE COMPARISONS **************************************

compare_exit:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "add" command
    jne .not_exit ; If chars don't match, it's not the "add" command
    cmp byte[di], 0; If we hit the end of the "add" command, it's a match, so jump to .is_add
    je exit ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "add" command pointer if chars match
    jmp compare_exit ; Loop to compare next char of user input to "add" command
.not_exit:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_add ; point di to "add" command string
    jmp compare_add
    
compare_add:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "add" command
    jne .not_add ; If chars don't match, it's not the "add" command
    cmp byte[di], 0; If we hit the end of the "add" command, it's a match, so jump to .is_add
    je is_add ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "add" command pointer if chars match
    jmp compare_add ; Loop to compare next char of user input to "add" command
.not_add:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_sub; point di to "clear" command string
    jmp compare_sub

compare_sub:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "sub" command
    jne .not_sub ; If chars don't match, it's not the "sub" command
    cmp byte[di], 0; If we hit the end of the "sub" command, it's a match, so jump to .is_clear
    je is_sub ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "sub" command pointer if chars match
    jmp compare_sub ; Loop to compare next char of user input to "sub" command
.not_sub:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_mul ; point di to "mul" command string
    jmp compare_mul

compare_mul:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "mul" command
    jne .not_mul ; If chars don't match, it's not the "mul" command
    cmp byte[di], 0; If we hit the end of the "mul" command, it's a match, so jump to .is_echo
    je is_mul ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "mul" command pointer if chars match
    jmp compare_mul ; Loop to compare next char of user input to "mul" command
.not_mul:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_exp ; point di to "exp" command string                 
    jmp compare_exp                      
                                  
compare_exp:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "exp" command
    jne .not_exp ; If chars don't match, it's not the "exp" command
    cmp byte[di], 0; If we hit the end of the "exp" command, it's a match, so jump to .is_run
    je is_exp ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "exp" command pointer if chars match
    jmp compare_exp ; Loop to compare next char of user input to "exp" command
.not_exp:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_help ; point di to "help" command string                                          
    jmp compare_help

compare_help:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "help" command
    jne .not_help ; If chars don't match, it's not the "help" command
    cmp byte[di], 0; If we hit the end of the "help" command, it's a match, so jump to .is_help
    je is_help ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "help" command pointer if chars match
    jmp compare_help ; Loop to compare next char of user input to "help" command
.not_help:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_clear ; point di to "clear" command string                                              
    jmp compare_clear                                                      

compare_clear:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "clear" command
    jne .not_clear ; If chars don't match, it's not the "clear" command
    cmp byte[di], 0; If we hit the end of the "clear" command, it's a match, so jump to .is_clear
    je is_clear ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "clear" command pointer if chars match
    jmp compare_clear ; Loop to compare next char of user input to "clear" command
.not_clear:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_echo ; point di to "echo" command string                                                                  
    jmp compare_echo
                                                                                  
compare_echo:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "echo" command
    jne .not_echo ; If chars don't match, it's not the "echo" command
    cmp byte[di], 0; If we hit the end of the "echo" command, it's a match, so jump to .is_echo
    je is_echo ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "echo" command pointer if chars match
    jmp compare_echo ; Loop to compare next char of user input to "echo" command
.not_echo:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_maloc ; point di to "maloc" command string                                                                                                                                                                    
    jmp compare_maloc                                                                                                                                                                                                                                                  
                                                                                                                                                                                                                                                                                                                                        
compare_maloc:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "maloc" command
    jne .not_maloc ; If chars don't match, it's not the "maloc" command
    cmp byte[di], 0; If we hit the end of the "maloc" command, it's a match, so jump to .is_maloc
    je is_maloc ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "maloc" command pointer if chars match
    jmp compare_maloc ; Loop to compare next char of user input to "maloc" command 

.not_maloc:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_daloc ; point di to "run" command string                                                                                                                                                                                                                                                                                                                                                                                                                          
    jmp compare_daloc                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        

compare_daloc:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "daloc" command
    jne .not_daloc ; If chars don't match, it's not the "daloc" command
    cmp byte[di], 0; If we hit the end of the "daloc" command, it's a match, so jump to .is_daloc
    je is_daloc ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "daloc" command pointer if chars match
    jmp compare_daloc ; Loop to compare next char of user input to "daloc" command
.not_daloc:
    mov si, bx ; reset pointer to start of cmd
    mov di, cmd_sdmtbl ; point di to "sdmtbl" command string
    jmp compare_sdmtbl
    
compare_sdmtbl:
    mov al, [si] ; Loads current char of user input into al
    cmp al, [di] ; Compares it to current char of "sdmtbl" command
    jne .not_sdmtbl ; If chars don't match, it's not the "sdmtbl" command
    cmp byte[di], 0; If we hit the end of the "sdmtbl" command, it's a match, so jump to .is_sdmtbl
    je is_sdmtbl ; If chars match, check next char
    inc si ; increment user input pointer
    inc di ; only increment "sdmtbl" command pointer if chars match
    jmp compare_sdmtbl ; Loop to compare next char of user input to "sdmtbl" command
.not_sdmtbl:
    jmp invalid_input_handler                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      

; **********************************************************************************                    

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              
; ********************** ESSENTIAL KERNEL FUNCTIONS ********************************                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        
exit:
    mov si, newline
    call print_kernel_message
    mov si, exitMessage
    call print_kernel_message
    ; --- Step 1: Check if APM is even supported ---
    mov ax, 5300h       ; APM Installation Check
    xor bx, bx          ; Device ID (0 = BIOS)
    int 15h
    jc .error           ; If Carry Flag is set, APM isn't supported

    ; --- Step 2: Connect to the Real Mode Interface ---
    mov ax, 5301h       ; APM Real Mode Connection
    xor bx, bx          ; Device ID (0 = BIOS)
    int 15h
    ; Ignore error if already connected

    ; --- Step 3: Enable Power Management for all devices ---
    mov ax, 5308h       ; Enable/Disable Power Management
    mov bx, 0001h       ; All devices managed by APM
    mov cx, 0001h       ; 1 = Enable
    int 15h

    ; --- Step 4: Set the Power State to OFF ---
    mov ax, 5307h       ; Set Power State
    mov bx, 0001h       ; All devices
    mov cx, 0003h       ; 3 = Power Off (0 = Ready, 1 = Standby, 2 = Suspend)
    int 15h
.error:
    ; If we reach here, the hardware refused to shut down.
    ; Fall back to the "Safe Halt"
    cli                 ; Disable interrupts so it stays frozen
    hlt
    jmp $

print_kernel_message:
    pusha
.next_char:
    lodsb   ; loads one char
    or al, al   ; sees if end of string has been reached
    jz .done    ; if end of string, finish operation
    mov ah, 0x0E    ; print mode
    int 0x10    ; BIOS print interrupt
    jmp .next_char  ; loop again
.done:
    popa
    ret     ; return to address where print_char was called
    
get_key:
    mov ah, 0x00    ;gets user input
    int 0x16
    ret

echo_char:
    mov ah, 0x0E    ; echoes character input by user
    int 0x10
    ret

; ************************************************************************************



; ****************************** DATA SECTOR ***********************************

BOOT_DRIVE: db 0

shellInputBuffer times 32 db 0
firstAttributeBuffer times 20 db 0
secondAttributeBuffer times 20 db 0

message db 'Hello from the kernel!', 13, 10, 0
selectionPrompt db "Type 's' to load shell, or 'e' to exit: ", 13, 10, 0
exitMessage db 'Goodbye.', 13, 10, 0
improperInput db 'Not a valid input... Try again.', 13, 10, 0
commandNotRecognized db 'Command not recognized!', 13, 10, 0
loadingShellMessage db 'Loading shell...', 13, 10, 0
initializedMessage db 'Initialized!', 13, 10, 0
noEchoAttGiven db 'Echo command must be followed by string!', 13, 10, 0
echoAttTooLong db 'Echo string exceded the character limit!', 13, 10, 0
echoNoStartingQuote db 'Echo command expecting quotes surrounding string!', 13, 10, 0
notAValidNumber db 'A number was expected for the add command!', 13, 10, 0
notAttributeGiven db 'Two attributes were expected for the add command!', 13, 10, 0
shellPrompt db 13, 10, 'Shell> ', 0
resultBuffer db '          ', 13, 10, 0

newline db 13, 10, 0

cmd_clear db 'clear', 0
cmd_echo db 'echo', 0
cmd_run db 'run', 0
cmd_exit db 'exit', 0
cmd_add db 'add', 0
cmd_sub db 'sub', 0
cmd_mul db 'mul', 0
cmd_exp db 'exp', 0
cmd_help db 'help', 0
cmd_maloc db 'maloc', 0
cmd_daloc db 'daloc', 0
cmd_sdmtbl db 'sdmtbl', 0

help_message:
    db 'Available Commands:', 13, 10
    db '-------------------', 13, 10
    db 'help   - Show list of commands and short description', 13, 10
    db 'add    - Add two numbers together (e.g., add 89 24)', 13, 10
    db 'sub    - Subtract two numbers (e.g., sub 109 56)', 13, 10
    db 'mul    - Multiply two numbers (e.g., mul 87 22)', 13, 10
    db 'exp    - Exponent operation (e.g., exp 7 3)', 13, 10
    db 'maloc  - Allocate memory by size/name (e.g., maloc mymem 100)', 13, 10
    db 'daloc  - Remove allocated memory by name (e.g., daloc mymem)', 13, 10
    db 'sdmtbl - Display table of memory names, sizes, and addresses', 13, 10
    db 'exit   - Shut down the computer', 13, 10
    db 'clear  - Clear the screen', 13, 10
    db 'echo   - Echo text to terminal (e.g., echo "hello world")', 13, 10, 0

; *******************************************************************************


times 4096 - ($ - $$) db 0   ; padding to 8 sectors
