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

dec_val dd 10       ; Множитель десятичной СС

start_pos dd ?
substr_len dd ?

buff db 200 dup(?)  ; Буффер для записи сообщения
origin_str db 200 dup(?)  ; Буффер для записи исходной строки
substr_str db 200 dup(?)  ; Буффер для записи подстроки


mess1 db "Программа выделяет подстроку заданной длины из строки, перемещаясь в обратном направлении от заданной позиции.", 13, 10, 0
mess2 db "Введите строку:", 13, 10, 0
mess3 db "Введите начальную позицию:", 13, 10, 0
mess4 db "Введите длину подстроки:", 13, 10, 0

err_short_value_mess db "Ошибка: Неверное значение.", 13, 10, 0
err_register_overflow_mess db "Ошибка: Переполнение регистра. Введено слишком большое число", 13, 10, 0
err_not_a_number_mess db "Ошибка: Введённая строка не является числом", 13, 10, 0

err_wrong_substr_len_mess db "Ошибка: Длина подстроки не может быть больше значения начального положения.", 13, 10, 0
err_substr_len_zero_less_mess db "Ошибка: Длина подстроки должна быть больше 0.", 13, 10, 0

err_big_start_pos_mess db "Ошибка: Начальное положение не может быть больше длины строки.", 13, 10, 0
err_start_pos_zero_less_mess db "Ошибка: Начальное положение должно быть больше 0.", 13, 10, 0

.code
; Выводит сообщение в консоль
; Входные данные:
; - регистр eax передаётся адрес буффера с сообщением, 
; - переменная d_out - дескриптор вывода
WriteMessage proc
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

; Считывает сообщение из консоли
; Входные данные:
; - offset buff - адрес буффера, куда будет записано сообщение, 
; - переменная d_in - дескриптор ввода
ReadMessage proc
    push 0
    push offset tmp_len
    push 200
    push offset buff
    push d_in
    call ReadConsoleA@20

    mov eax, 0
    mov ebx, offset buff
    add ebx, tmp_len
    mov [ebx], eax

    ret
ReadMessage endp

; Меняет кодировку сообщения на DOS'овскую
; Входные данные:
; - регистр eax - адрес буффера с сообщением
MessageToDosFormat proc
    push eax
    push eax
    call CharToOemA@8

    ret
MessageToDosFormat endp


; Переводит текст в число
; Входные данные:
; - регистр esi - адрес начала текста
TextToInt proc
    ; Получение длины текста
    push esi
    call lstrlenA@4
    mov ecx, eax
    sub ecx, 2          ; Исключение из длины терминальных символов

    ; Ошибка, если строка пустая
    cmp ecx, 0
    jbe err_short_value

    ; Проверка первого символа. Если это "-", в регистр ebx 
    ; устанавливается флаг 1, иначе переход к start
    mov al, [esi]
    cmp al, '-'
    jne start

    inc esi             ; перемещение указателя на новый символ
    dec ecx             ; уменьшение значения длины числа
    xor ebx, ebx
    mov ebx, 1

    start:
        ; Ошибка, если строка пустая или состоит только из символа "-"
        cmp ecx, 0
        jbe err_short_value

        xor edx, edx
    start_loop:
        ; Перевод на новый разряд прошлого полученного числа
        mov eax, edx
        mul dec_val
        mov edx, eax
        ; Ошибка, если случилось переполнение регистра
        jo err_register_overflow

        xor eax, eax
        mov al, [esi]
        cmp al, '0'
        jb err_not_a_number
        cmp al, '9'
        ja err_not_a_number
        sub al, '0'
        add edx, eax
        ; Ошибка, если случилось переполнение регистра
        jo err_register_overflow
        
        inc esi
    loop start_loop
    mov eax, edx


    cmp ebx, 1
    jne proc_end
        xor eax, 0ffffffffh
        add eax, 1

    proc_end:

    ret

    err_short_value:
        mov eax, offset err_short_value_mess
        call MessageToDosFormat
        mov ebx, offset err_short_value_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4
    
    err_register_overflow:
        mov eax, offset err_register_overflow_mess
        call MessageToDosFormat
        mov ebx, offset err_register_overflow_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4
    
    err_not_a_number:
        mov eax, offset err_not_a_number_mess
        call MessageToDosFormat
        mov ebx, offset err_not_a_number_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4
TextToInt endp

; Функция выделяет подстроку определённой длины из строки, начиная с заданного начального положения.
; Перемещение происходит в обратном направлении, т.е. справа налево.
; Адрес подстроки записывается в регистр edi
; Входные параметры:
; - регистр eax - начальное положение
; - регистр ebx - длина подстроки
; - регистр esi - адрес исходной строки
; - регистр edi - адрес приёмника
SelectReversedSubstring proc

    ; Проверка начального положения
    push eax

    push esi
    call lstrlenA@4;
    sub eax, 2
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
        mov eax, offset err_big_start_pos_mess
        call MessageToDosFormat
        mov ebx, offset err_big_start_pos_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_start_pos_zero_less:
        mov eax, offset err_start_pos_zero_less_mess
        call MessageToDosFormat
        mov ebx, offset err_start_pos_zero_less_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_wrong_substr_len:
        mov eax, offset err_wrong_substr_len_mess
        call MessageToDosFormat
        mov ebx, offset err_wrong_substr_len_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4

    err_substr_len_zero_less:
        mov eax, offset err_substr_len_zero_less_mess
        call MessageToDosFormat
        mov ebx, offset err_substr_len_zero_less_mess
        call WriteMessage
        
        push 0
        call ExitProcess@4
        
SelectReversedSubstring endp


; Функция копирует строку из источника esi в приёмник Edi
; Входные параметры:
; - регистр esi - адрес источника
; - регистр edi - адрес приёмника
CopyString proc
    push esi
    call lstrlenA@4
    mov ecx, eax

    cld
    rep movsb
    ret
CopyString endp



; Главная функция
main proc
; Получение дескриптора на вывод
push -11
call GetStdHandle@4
mov d_out, eax

; Получение дескриптора на ввод
push -10
call GetStdHandle@4
mov d_in, eax


; Вывод первого сообщения
mov eax, offset mess1
call MessageToDosFormat
mov ebx, offset mess1
call WriteMessage




; Вывод сообщения о вводе строки
mov eax, offset mess2
call MessageToDosFormat
mov ebx, offset mess2
call WriteMessage

; Ввод строки
call ReadMessage
mov esi, offset buff
mov edi, offset origin_str
call CopyString




; Вывод сообщения о вводе начальной позиции
mov eax, offset mess3
call MessageToDosFormat
mov ebx, offset mess3
call WriteMessage

; Ввод начальной позиции
call ReadMessage
mov esi, offset buff
call TextToInt
mov start_pos, eax


; Вывод сообщения о вводе размера подстроки
mov eax, offset mess4
call MessageToDosFormat
mov ebx, offset mess4
call WriteMessage

; Ввод размера подстроки
call ReadMessage
mov esi, offset buff
call TextToInt
mov substr_len, eax

mov eax, start_pos
mov ebx, substr_len
mov esi, offset origin_str
mov edi, offset substr_str
call SelectReversedSubstring

mov esi, offset substr_str

; Вывод подстроки
mov ebx, offset substr_str
call WriteMessage

push 0
call ExitProcess@4
main endp
end main