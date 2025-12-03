.386
.model flat, stdcall
option casemap: none

extern lstrlenA@4: proc
extern WriteConsoleA@20: proc
extern ReadConsoleA@20: proc
extern ExitProcess@4: proc
extern GetStdHandle@4: proc
extern CharToOemA@8: proc
.data
d_out dd ?          ; Дескриптор вывода
d_in dd ?           ; Дескриптор ввода

tmp_len dd ?        ; Временная переменная для записи длины сообщения




err_wrong_substr_len_mess db "Ошибка: Длина подстроки не может быть больше значения начального положения.", 13, 10, 0
err_substr_len_zero_less_mess db "Ошибка: Длина подстроки должна быть больше 0.", 13, 10, 0

err_big_start_pos_mess db "Ошибка: Начальное положение не может быть больше длины строки.", 13, 10, 0
err_start_pos_zero_less_mess db "Ошибка: Начальное положение должно быть больше 0.", 13, 10, 0

.code

WriteMessage proc
    push -11
    call GetStdHandle@4
    mov d_out, eax

    push ebx
    call lstrlenA@4

    push 0
    push offset tmp_len
    push eax
    push ebx
    push d_out
    call WriteConsoleA@20

    ret
WriteMessage endp



MessageToDosFormat proc
    push eax
    push eax
    call CharToOemA@8

    ret
MessageToDosFormat endp


SelectReversedSubstring proc _start_pos:DWORD, _substr_len:DWORD, _str_in:PTR BYTE, _str_out:PTR BYTE
    mov eax, _start_pos
    mov ebx, _substr_len
    mov esi, _str_in
    mov edi, _str_out

    ; Проверка начального положения
    push eax

    push esi
    call lstrlenA@4;
    ;sub eax, 2
    mov ecx, eax

    pop eax
    cmp eax, ecx
    jg err_big_start_pos


    cmp eax, 0
    jle err_start_pos_zero_less
    ; -------------------


    ; Проверка длины подстроки
    cmp eax, ebx
    jl err_wrong_substr_len

    cmp ebx, 0
    jle err_substr_len_zero_less
    ; -------------------

    cld
    mov ecx, eax
    dec ecx
    cmp ecx, 0
    je next1

    str_shift_loop:
        inc esi
    loop str_shift_loop

    next1:

    mov ecx, ebx
    dec ecx
    cmp ecx, 0
    je next2

    str_shift2_loop:
        inc edi
    loop str_shift2_loop

    next2:
    mov ecx, ebx
    std
    rep movsb

    cld
    ret


    err_big_start_pos:
        ;mov eax, offset err_big_start_pos_mess
        ;call MessageToDosFormat
        mov ebx, offset err_big_start_pos_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_start_pos_zero_less:
        ;mov eax, offset err_start_pos_zero_less_mess
        ;call MessageToDosFormat
        mov ebx, offset err_start_pos_zero_less_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_wrong_substr_len:
        ;mov eax, offset err_wrong_substr_len_mess
        ;call MessageToDosFormat
        mov ebx, offset err_wrong_substr_len_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_substr_len_zero_less:
        ;mov eax, offset err_substr_len_zero_less_mess
        ;call MessageToDosFormat
        mov ebx, offset err_substr_len_zero_less_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4
        
SelectReversedSubstring endp
end
