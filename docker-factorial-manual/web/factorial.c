// SPDX-License-Identifier: Apache-2.0
// Copyright (c) 2026 Humberto VALERA

// Reads an integer from numero.txt, in the current directory, and prints
// its factorial.

#include <stdio.h>

#define FILE_NAME "numero.txt"

// 12! = 479001600 is the biggest factorial that fits in a 32-bit int.
#define MAX_N 12

int main(void)
{
    int n;
    int factorial = 1;
    FILE *file = fopen(FILE_NAME, "r");

    if (file == NULL)
    {
        perror(FILE_NAME);
        return 1;
    }

    if (fscanf(file, "%d", &n) != 1)
    {
        fprintf(stderr, "%s does not contain an integer\n", FILE_NAME);
        fclose(file);
        return 1;
    }

    fclose(file);

    if (n < 0 || n > MAX_N)
    {
        fprintf(stderr, "%d is not between 0 and %d\n", n, MAX_N);
        return 1;
    }

    for (int i = 2; i <= n; i++)
    {
        factorial *= i;
    }

    printf("%d! = %d\n", n, factorial);

    return 0;
}
