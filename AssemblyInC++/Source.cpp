#include <iostream>
#include <windows.h>

extern "C" void __stdcall SelectReversedSubstring(int _start_pos, int _substr_len, const char* str_in, const char* str_out);

void main() {
   const char buff1[256]{0};
   const char buff2[256]{0};
   int start_pos = 0;
   int substr_len = 0;


   //setlocale(LC_ALL, "ru");
   SetConsoleCP(1251);
   SetConsoleOutputCP(1251);

   printf_s("Программа выделяет подстроку заданной длины из строки, перемещаясь в обратном направлении от заданной позиции.\n");
   printf_s("Введите строку:\n");
   scanf_s("%s", buff1, 256);

   printf_s("Введите начальную позицию:\n");
   scanf_s("%d", &start_pos);

   printf_s("Введите размер подстроки:\n");
   scanf_s("%d", &substr_len);

   SelectReversedSubstring(start_pos, substr_len, buff1, buff2);

   printf_s("Полученная подстрока: %s\n", buff2);
}