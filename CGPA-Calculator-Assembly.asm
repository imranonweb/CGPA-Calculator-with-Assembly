

;https://github.com/imranonweb

TITLE "CGPA Analyzer"

.MODEL small
.STACK 256

; ============================================================================
; DATA SEGMENT
; ============================================================================
.DATA

; ----------------------------------------------------------------------------
; User Interface Messages
; ----------------------------------------------------------------------------
newline      DB 0DH, 0AH, "$"                     ; Carriage return + line feed
welcome      DB "******** Welcome to the CGPA Analyzer ***********$"
thanks       DB 0DH,0AH,0DH,0AH,"Thanks for using our program. See you again... $"

; Main menu
ask          DB 0DH,0AH,"Now What you want to do?",0DH,0AH
             DB "1- GPA ",0DH,0AH
             DB "2- CGPA ",0DH,0AH
             DB "3- Exit ",0DH,0AH,"$"

; Error messages
invalid_     DB 0DH,0AH,"Invalid input. Please enter 1, 2 or 3$"
invalidG     DB 0DH,0AH,"Invalid grade. Please re-enter. $"
invalid      DB 0DH,0AH,"Invalid input. Please enter number 1-4: $"

; GPA prompts
subject      DB 0DH,0AH,"How many subjects do you have? $"
grade        DB 0DH,0AH,"Enter grade for subject $"
creditHour   DB 0DH,0AH,"Enter credit hours for that subject: $"
show         DB 0DH,0AH,"Your GPA is: $"

; CGPA prompts
numSemesters DB 0DH,0AH,"How many semesters? (1-8): $"
semesterMsg  DB 0DH,0AH,"--- Semester $"
enterGPA     DB 0DH,0AH,"Enter GPA for this semester (format: X.Y): $"
enterCredits DB 0DH,0AH,"Enter total credit hours for this semester (1-40): $"
showCGPA     DB 0DH,0AH,"Your CGPA is: $"

; CGPA error messages
invalidSem   DB 0DH,0AH,"Invalid input. Please enter 1-8: $"
invalidCH    DB 0DH,0AH,"Invalid credit hours. Please enter 1-40: $"
invalidGPA   DB 0DH,0AH,"Invalid GPA. Please enter value between 0.0 and 4.0: $"

; ----------------------------------------------------------------------------
; Grade Point Lookup Table
; ----------------------------------------------------------------------------
; Stores grade points in fixed-point format (integer, decimal)
; Each grade uses 2 bytes: [integer_part, decimal_part]
; Example: 3.7 is stored as [3, 7]
;
; Index:  0    2    4    6    8    10   12   14   16   18
; Grade:  A+   A    A-   B+   B    B-   C+   C    D    F
; Points: 4.0  3.7  3.5  3.2  3.0  2.7  2.5  2.2  2.0  0.0
; ----------------------------------------------------------------------------
gradePoints  DB 4,0, 3,7, 3,5, 3,2, 3,0, 2,7, 2,5, 2,2, 2,0, 0,0

; ----------------------------------------------------------------------------
; GPA Calculation Variables
; ----------------------------------------------------------------------------
nSub         DB 0         ; Number of subjects entered by user
i            DB 0         ; Loop counter for iterating through subjects/semesters
total        DB 0,0       ; Sum of (grade_points × credit_hours) - fixed-point format
tch          DB 0         ; Total credit hours accumulated
result       DB 0,0       ; Final GPA result in fixed-point format (X.Y)
gradeLetter  DB 0         ; Stores the grade letter (A, B, C, D, F)
gradeMod     DB 0         ; Stores grade modifier (+, -, or Enter for none)
var          DB 0,0       ; Temporary variable for intermediate calculations

; ----------------------------------------------------------------------------
; CGPA Calculation Variables
; ----------------------------------------------------------------------------
nSem         DB 0         ; Number of semesters
cgpaTotal    DB 0,0       ; Sum of (GPA × credit_hours) for all semesters
cgpaCH       DB 0         ; Total credit hours across all semesters
cgpaResult   DB 0,0       ; Final CGPA result in fixed-point format (X.Y)
tempGPA      DB 0,0       ; Temporary storage for semester GPA input
tempCH       DB 0         ; Temporary storage for semester credit hours

; ============================================================================
; CODE SEGMENT
; ============================================================================
.CODE

; ----------------------------------------------------------------------------
; MAIN PROCEDURE
; Entry point of the program
; ----------------------------------------------------------------------------
main PROC
    .startup                        ; Initialize DS and ES registers
    
    ; Display welcome message
    lea dx, welcome
    call displayString

; ----------------------------------------------------------------------------
; Main Menu Loop
; Continuously displays menu until user chooses to exit
; ----------------------------------------------------------------------------
repeat:
    lea dx, ask
    call displayString
    call input                      ; Get user's menu choice
    call clearBuffer
    
    ; Process menu selection
    cmp al, '1'
    JE do_gpa                       ; Option 1: Calculate GPA
    cmp al, '2'
    JE do_cgpa                      ; Option 2: Calculate CGPA
    cmp al, '3'
    JE exitProgram                  ; Option 3: Exit
    
    ; Invalid input - show error and repeat
    lea dx, invalid_
    call displayString
    jmp repeat

; ============================================================================
; GPA CALCULATION SECTION
; Calculates GPA based on individual subject grades and credit hours
; Formula: GPA = S(grade_points × credit_hours) / S(credit_hours)
; ============================================================================
do_gpa:
    call cls                        ; Clear screen for better UX
    jmp main_loop

main_loop:
    ; Initialize/Reset all variables to 0 for fresh calculation
    mov i, 0
    mov total, 0
    mov total+1, 0
    mov tch, 0
    mov result, 0
    mov result+1, 0

    ; Prompt user for number of subjects
    lea dx, subject
    call displayString

getSubjects:
    call input
    call clearBuffer
    call asciiToNum                 ; Convert ASCII digit to number
    
    ; Validate input: must be between 1 and 9
    cmp al, 1
    JB invalid_input                ; Jump if Below 1
    cmp al, 9
    JA invalid_input                ; Jump if Above 9
    
    mov nSub, al
    jmp startGPA

invalid_input:
    lea dx, invalid
    call displayString
    jmp getSubjects

; ----------------------------------------------------------------------------
; Subject Processing Loop
; Iterates through each subject to collect grades and credit hours
; ----------------------------------------------------------------------------
startGPA:
    mov cl, nSub                    ; CL = loop counter (number of subjects)
    mov i, 0                        ; i = current subject index (0-based)
    
nextSubject:
    ; Display: "Enter grade for subject X"
    lea dx, grade
    call displayString
    mov dl, i
    add dl, 31h                     ; Convert: 0?'1', 1?'2', 2?'3', etc.
    call displayChr
    lea dx, newline
    call displayString

getGrade:
    ; Get grade letter (A, B, C, D, F)
    call input
    call clearBuffer
    mov gradeLetter, al
    
    ; Check for grade modifier (+, -, or none)
    call peekInput                  ; Look ahead without consuming input
    call input                      ; Get the modifier or Enter key
    call clearBuffer
    mov gradeMod, al
    
    call compute                    ; Convert grade to grade points (e.g., A+ ? 4.0)

    ; Get credit hours for this subject
    lea dx, creditHour
    call displayString

getCredit:
    call input
    call clearBuffer
    call asciiToNum
    
    ; Validate: credit hours must be 1-4
    cmp al, 1
    JB invalid_credit
    cmp al, 4
    JA invalid_credit
    
    ; Process this subject's contribution to GPA
    add tch, al                     ; Accumulate total credit hours
    mov bl, al
    call multiply                   ; var = grade_points × credit_hours
    call sum                        ; total += var
    
    ; Move to next subject
    inc i
    cmp i, cl                       ; Check if all subjects processed
    jl nextSubject                  ; Loop if more subjects remain
    jmp showResult

invalid_credit:
    lea dx, invalid
    call displayString
    jmp getCredit

; ----------------------------------------------------------------------------
; Display GPA Result
; Shows the calculated GPA in X.Y format
; ----------------------------------------------------------------------------
showResult:
    call ComputeResult              ; Calculate: GPA = total / tch
    
    lea dx, show
    call displayString
    
    ; Display integer part
    mov dl, [result]
    add dl, 30h                     ; Convert number to ASCII
    call displayChr
    
    ; Display decimal point
    mov dl, '.'
    call displayChr
    
    ; Display decimal part
    mov dl, [result+1]
    add dl, 30h
    call displayChr
    
    jmp repeat                      ; Return to main menu

; ============================================================================
; CGPA CALCULATION SECTION
; Calculates CGPA across multiple semesters
; Formula: CGPA = S(semester_GPA × semester_credits) / S(all_credits)
; ============================================================================
do_cgpa:
    call cls
    
    ; Initialize/Reset CGPA variables
    mov cgpaTotal, 0
    mov cgpaTotal+1, 0
    mov cgpaCH, 0
    mov cgpaResult, 0
    mov cgpaResult+1, 0
    mov i, 0

    ; Prompt for number of semesters
    lea dx, numSemesters
    call displayString

getSemesters:
    call input
    call clearBuffer
    call asciiToNum
    
    ; Validate: 1-8 semesters
    cmp al, 1
    JB invalid_semester
    cmp al, 8
    JA invalid_semester
    
    mov nSem, al
    jmp startCGPA

invalid_semester:
    lea dx, invalidSem
    call displayString
    jmp getSemesters

; ----------------------------------------------------------------------------
; Semester Processing Loop
; Iterates through each semester to collect GPA and credit hours
; ----------------------------------------------------------------------------
startCGPA:
    mov cl, nSem                    ; CL = loop counter (number of semesters)
    mov i, 0                        ; i = current semester index (0-based)

nextSemester:
    ; Display: "--- Semester X ---"
    lea dx, semesterMsg
    call displayString
    mov dl, i
    add dl, 31h                     ; Convert: 0?'1', 1?'2', etc.
    call displayChr
    lea dx, newline
    call displayString

    ; --------------------------------------------------------------------
    ; Get GPA for this semester
    ; Expected format: X.Y (e.g., 3.7)
    ; --------------------------------------------------------------------
    lea dx, enterGPA
    call displayString
    
getGPAInput:
    call input                      ; Get integer part (X in X.Y)
    call clearBuffer
    call asciiToNum
    mov tempGPA, al
    
    call input                      ; Skip the decimal point '.'
    call clearBuffer
    
    call input                      ; Get decimal part (Y in X.Y)
    call clearBuffer
    call asciiToNum
    mov tempGPA+1, al
    
    ; Validate GPA range (must be 0.0 to 4.0)
    call validateGPA
    cmp al, 0                       ; AL = 0 means invalid
    JE invalid_gpa_range
    
    jmp getCreditsInput

invalid_gpa_range:
    lea dx, invalidGPA
    call displayString
    jmp getGPAInput

    ; --------------------------------------------------------------------
    ; Get Credit Hours for this semester
    ; Accepts 1 or 2 digit input (1-40)
    ; --------------------------------------------------------------------
getCreditsInput:
    lea dx, enterCredits
    call displayString
    
getCreditHours:
    call input                      ; Get first digit
    call clearBuffer
    call asciiToNum
    mov bl, al                      ; Store first digit in BL
    
    call peekInput                  ; Check if there's a second digit
    cmp al, 0DH                     ; 0DH = Enter key
    JE single_digit_ch              ; If Enter, it's a single digit (1-9)
    
    ; Handle two-digit input (10-40)
    call input                      ; Get second digit
    call clearBuffer
    call asciiToNum
    
    ; CRITICAL BUG FIX:
    ; Use DH instead of CL to avoid overwriting the loop counter!
    ; Original bug: Using CL here would overwrite the semester count,
    ; causing the loop to exit prematurely or run too many times.
    mov dh, al                      ; Store second digit in DH (safe register)
    mov al, bl                      ; Get first digit
    mov ah, 0
    mov dl, 10
    mul dl                          ; AL = first_digit × 10
    add al, dh                      ; AL = (first_digit × 10) + second_digit
    jmp validate_ch
    
single_digit_ch:
    mov al, bl                      ; Use single digit value
    
validate_ch:
    ; Validate: credit hours must be 1-40
    cmp al, 1
    JB invalid_cgpa_credit
    cmp al, 40
    JA invalid_cgpa_credit
    
    mov tempCH, al
    add cgpaCH, al                  ; Accumulate total credit hours

    ; --------------------------------------------------------------------
    ; Calculate weighted GPA for this semester
    ; weighted_gpa = GPA × credit_hours
    ; --------------------------------------------------------------------
    mov bl, tempCH
    
    ; Multiply integer part of GPA by credit hours
    mov al, tempGPA
    mul bl
    add cgpaTotal, al
    
    ; Multiply decimal part of GPA by credit hours
    mov al, tempGPA+1
    mul bl
    add cgpaTotal+1, al
    
    call normalizeCGPA              ; Handle decimal overflow (carry if >= 10)

    ; Move to next semester
    inc i
    cmp i, cl                       ; Check if all semesters processed
    jl nextSemester                 ; Loop if more semesters remain
    jmp showCGPAResult

invalid_cgpa_credit:
    lea dx, invalidCH
    call displayString
    jmp getCreditHours

; ----------------------------------------------------------------------------
; Display CGPA Result
; Shows the calculated CGPA in X.Y format
; ----------------------------------------------------------------------------
showCGPAResult:
    call ComputeCGPA                ; Calculate: CGPA = cgpaTotal / cgpaCH
    
    lea dx, showCGPA
    call displayString
    
    ; Display integer part
    mov dl, [cgpaResult]
    add dl, 30h
    call displayChr
    
    ; Display decimal point
    mov dl, '.'
    call displayChr
    
    ; Display decimal part
    mov dl, [cgpaResult+1]
    add dl, 30h
    call displayChr
    
    jmp repeat                      ; Return to main menu

; ----------------------------------------------------------------------------
; Exit Program
; ----------------------------------------------------------------------------
exitProgram:
    lea dx, thanks
    call displayString
    .EXIT
main ENDP

; ============================================================================
; UTILITY PROCEDURES
; Low-level helper functions for I/O operations
; ============================================================================

; ----------------------------------------------------------------------------
; displayChr - Display a single character
; Input: DL = ASCII character to display
; ----------------------------------------------------------------------------
displayChr PROC
    mov ah, 02h                     ; DOS function 02h: Display character
    int 21h                         ; Call DOS interrupt
    ret
displayChr ENDP

; ----------------------------------------------------------------------------
; displayString - Display a string terminated by '$'
; Input: DX = offset of string to display
; ----------------------------------------------------------------------------
displayString PROC
    mov ah, 09h                     ; DOS function 09h: Display string
    int 21h                         ; Call DOS interrupt
    ret
displayString ENDP

; ----------------------------------------------------------------------------
; input - Read a single character from keyboard
; Output: AL = ASCII code of character pressed
; ----------------------------------------------------------------------------
input PROC
    mov ah, 01h                     ; DOS function 01h: Read character with echo
    int 21h                         ; Call DOS interrupt
    ret
input ENDP

; ----------------------------------------------------------------------------
; asciiToNum - Convert ASCII digit to numeric value
; Input: AL = ASCII character ('0'-'9')
; Output: AL = numeric value (0-9)
; Example: '5' (ASCII 53) ? 5
; ----------------------------------------------------------------------------
asciiToNum PROC
    sub al, 30h                     ; Subtract ASCII code of '0' (48 decimal)
    ret
asciiToNum ENDP

; ----------------------------------------------------------------------------
; peekInput - Check keyboard buffer without removing character
; Output: AL = ASCII code of next character (if available)
; Note: This function only looks ahead; it doesn't consume the input
; ----------------------------------------------------------------------------
peekInput PROC
    mov ah, 01h                     ; BIOS function 01h: Check keyboard status
    int 16h                         ; Call BIOS interrupt (doesn't remove key)
    mov ah, 0                       ; Clear AH
    ret
peekInput ENDP

; ----------------------------------------------------------------------------
; clearBuffer - Clear the keyboard input buffer
; Removes all pending keystrokes from the buffer
; ----------------------------------------------------------------------------
clearBuffer PROC
clear_loop:
    mov ah, 01h
    int 16h                         ; Check if any key is waiting
    jz done                         ; ZF=1 means buffer is empty
    mov ah, 00h
    int 16h                         ; Remove key from buffer
    jmp clear_loop
done:
    ret
clearBuffer ENDP

; ============================================================================
; VALIDATION PROCEDURES
; Input validation and range checking
; ============================================================================

; ----------------------------------------------------------------------------
; validateGPA - Check if GPA is in valid range (0.0 to 4.0)
; Input: tempGPA = GPA to validate (fixed-point format)
; Output: AL = 1 if valid, 0 if invalid
; ----------------------------------------------------------------------------
validateGPA PROC
    mov al, tempGPA
    
    ; Check if integer part is 0-4
    cmp al, 0
    JB gpa_invalid                  ; Reject if less than 0
    cmp al, 4
    JA gpa_invalid                  ; Reject if greater than 4
    
    ; Special case: if integer part is 4, decimal must be 0
    ; (4.0 is valid, but 4.1-4.9 are not)
    cmp al, 4
    JE check_four
    
    jmp gpa_valid                   ; For 0-3, any decimal is valid

check_four:
    mov al, tempGPA+1
    cmp al, 0
    JE gpa_valid                    ; 4.0 is valid
    jmp gpa_invalid                 ; 4.1+ is invalid

gpa_valid:
    mov al, 1                       ; Return 1 = valid
    ret

gpa_invalid:
    mov al, 0                       ; Return 0 = invalid
    ret
validateGPA ENDP

; ============================================================================
; GRADE CONVERSION PROCEDURES
; Convert letter grades (A+, A, A-, B+, etc.) to numeric grade points
; ============================================================================

; ----------------------------------------------------------------------------
; compute - Convert letter grade to grade points
; Input: 
;   gradeLetter = grade letter (A, B, C, D, F)
;   gradeMod = modifier (+, -, or 0DH for none)
; Output: var = grade points in fixed-point format
; 
; Grade Point Scale:
;   A+ = 4.0    B+ = 3.2    C+ = 2.5    D  = 2.0
;   A  = 3.7    B  = 3.0    C  = 2.2    F  = 0.0
;   A- = 3.5    B- = 2.7
; ----------------------------------------------------------------------------
compute PROC
    mov bl, gradeLetter
    mov bh, gradeMod

    ; Determine base index in gradePoints table
    cmp bl, 'A'
    JE A_Label
    cmp bl, 'B'
    JE B_Label
    cmp bl, 'C'
    JE C_Label
    cmp bl, 'D'
    JE D_Label
    cmp bl, 'F'
    JE F_Label
    jmp invalid_grade

A_Label: 
    mov si, 0                       ; A+ starts at index 0
    jmp ModCheck
B_Label: 
    mov si, 6                       ; B+ starts at index 6
    jmp ModCheck
C_Label: 
    mov si, 12                      ; C+ starts at index 12
    jmp ModCheck
D_Label: 
    mov si, 16                      ; D is at index 16
    jmp ModCheck
F_Label: 
    mov si, 18                      ; F is at index 18
    jmp ModCheck

ModCheck:
    ; D and F grades have no modifiers (no D+, D-, F+, F-)
    cmp bl, 'D'
    JE normal
    cmp bl, 'F'
    JE normal
    
    ; Check modifier type
    cmp bh, '+'
    JE plus
    cmp bh, '-'
    JE minus
    cmp bh, 0DH                     ; 0DH = Enter key (no modifier)
    JE normal
    jmp invalid_grade               ; Invalid modifier

plus:
    ; SI already points to + grade (A+, B+, C+)
    jmp fetchGrade
normal:
    add si, 2                       ; Move to normal grade (A, B, C)
    jmp fetchGrade
minus:
    add si, 4                       ; Move to - grade (A-, B-, C-)
    jmp fetchGrade

invalid_grade:
    lea dx, invalidG
    call displayString
    lea dx, newline
    call displayString
    jmp getGrade                    ; Re-prompt for grade

fetchGrade:
    ; Load grade points from table into var
    mov al, gradePoints[si]         ; Integer part
    mov var, al
    mov al, gradePoints[si+1]       ; Decimal part
    mov var+1, al
    ret
compute ENDP

; ============================================================================
; ARITHMETIC PROCEDURES
; Fixed-point arithmetic operations for GPA calculations
; ============================================================================

; ----------------------------------------------------------------------------
; multiply - Multiply grade points by credit hours
; Input: 
;   var = grade points (fixed-point)
;   bl = credit hours
; Output: var = product (fixed-point)
; 
; Example: 3.7 × 3 = 11.1
;   var = [3, 7], bl = 3
;   After: var = [11, 1]
; ----------------------------------------------------------------------------
multiply PROC
    ; Multiply integer part
    mov al, var
    mul bl
    mov var, al
    
    ; Multiply decimal part
    mov al, var+1
    mul bl
    mov var+1, al
    
    call normalizeVar               ; Handle carries
    ret
multiply ENDP

; ----------------------------------------------------------------------------
; normalizeVar - Handle decimal overflow in var
; If var+1 >= 10, carry the tens digit to var
; 
; Example: var = [9, 21] ? [11, 1]
;   21 ÷ 10 = 2 remainder 1
;   var = 9 + 2 = 11, var+1 = 1
; ----------------------------------------------------------------------------
normalizeVar PROC
    mov al, var+1
    mov ah, 0
    mov bl, 10
    div bl                          ; AL = quotient, AH = remainder
    
    cmp al, 0
    JE no_carry                     ; No carry needed
    
    add var, al                     ; Add carry to integer part
    mov var+1, ah                   ; Store remainder as new decimal
no_carry:
    ret
normalizeVar ENDP

; ----------------------------------------------------------------------------
; sum - Add var to running total
; Input: var (value to add), total (accumulator)
; Output: total += var
; ----------------------------------------------------------------------------
sum PROC
    mov al, var
    add total, al
    mov al, var+1
    add total+1, al
    call normalizeTotal
    ret
sum ENDP

; ----------------------------------------------------------------------------
; normalizeTotal - Handle decimal overflow in total
; Same logic as normalizeVar, but operates on total variable
; ----------------------------------------------------------------------------
normalizeTotal PROC
    mov al, total+1
    mov ah, 0
    mov bl, 10
    div bl
    
    cmp al, 0
    JE no_carry2
    
    add total, al
    mov total+1, ah
no_carry2:
    ret
normalizeTotal ENDP

; ----------------------------------------------------------------------------
; normalizeCGPA - Handle decimal overflow in cgpaTotal
; Same logic as normalizeVar, but operates on cgpaTotal variable
; ----------------------------------------------------------------------------
normalizeCGPA PROC
    mov al, cgpaTotal+1
    mov ah, 0
    mov bl, 10
    div bl
    
    cmp al, 0
    JE no_carry3
    
    add cgpaTotal, al
    mov cgpaTotal+1, ah
no_carry3:
    ret
normalizeCGPA ENDP

; ============================================================================
; RESULT CALCULATION PROCEDURES
; Calculate final GPA/CGPA with proper decimal precision
; ============================================================================

; ----------------------------------------------------------------------------
; ComputeResult - Calculate final GPA
; Formula: GPA = total_grade_points / total_credit_hours
; 
; Algorithm:
; 1. Divide integer part by credit hours ? get integer GPA
; 2. Take remainder × 10, add decimal part
; 3. Divide result by credit hours ? get first decimal digit
; 
; Example: total = 24.8, tch = 7
;   Step 1: 24 ÷ 7 = 3 remainder 3
;   Step 2: 3 × 10 + 8 = 38
;   Step 3: 38 ÷ 7 = 5
;   Result: 3.5
; ----------------------------------------------------------------------------
ComputeResult PROC
    ; Step 1: Calculate integer part
    mov al, total                   ; AL = integer part of accumulated total
    mov ah, 0
    mov bl, tch                     ; BL = total credit hours (divisor)
    div bl                          ; AL = quotient, AH = remainder
    mov result, al                  ; Store integer part of GPA

    ; Step 2: Process remainder to get decimal digit
    mov al, ah                      ; AL = remainder from division
    mov ah, 0
    mov cl, 10
    mul cl                          ; AX = remainder × 10
    
    ; Add the stored decimal part
    mov cl, total+1
    mov ch, 0
    add ax, cx                      ; AX = (remainder × 10) + decimal_part
    
    ; Step 3: Divide by credit hours to get first decimal digit
    div bl                          ; AL = decimal digit
    mov result+1, al

    ; Safety check: ensure decimal is 0-9
    cmp result+1, 10
    JL valid_decimal
    mov result+1, 9                 ; Cap at 9 if overflow

valid_decimal:
    ret
ComputeResult ENDP

; ----------------------------------------------------------------------------
; ComputeCGPA - Calculate final CGPA
; Formula: CGPA = S(GPA × credits) / S(credits)
; 
; Uses the same algorithm as ComputeResult, but with CGPA variables
; ----------------------------------------------------------------------------
ComputeCGPA PROC
    ; Step 1: Calculate integer part
    mov al, cgpaTotal
    mov ah, 0
    mov bl, cgpaCH
    div bl
    mov cgpaResult, al
    
    ; Step 2: Process remainder to get decimal digit
    mov al, ah
    mov ah, 0
    mov cl, 10
    mul cl
    
    mov cl, cgpaTotal+1
    mov ch, 0
    add ax, cx
    
    ; Step 3: Divide by credit hours to get first decimal digit
    div bl
    mov cgpaResult+1, al

    ; Safety check: ensure decimal is 0-9
    cmp cgpaResult+1, 10
    JL valid_cgpa_decimal
    mov cgpaResult+1, 9

valid_cgpa_decimal:
    ret
ComputeCGPA ENDP

; ============================================================================
; SCREEN MANAGEMENT PROCEDURES
; ============================================================================

; ----------------------------------------------------------------------------
; cls - Clear screen and reset cursor
; Uses BIOS interrupt 10h for screen manipulation
; ----------------------------------------------------------------------------
cls PROC
    mov ax, 0600h                   ; AH=06 (scroll), AL=00 (full screen)
    mov bh, 3Eh                     ; Attribute: cyan bg (3), yellow text (E)
    mov cx, 0                       ; Top-left corner (row 0, col 0)
    mov dx, 184Fh                   ; Bottom-right (row 24, col 79)
    int 10h                         ; BIOS video interrupt
    
    ; Move cursor to top-left
    mov ah, 02h                     ; Set cursor position
    mov bh, 0                       ; Page 0
    mov dx, 0000h                   ; Row 0, Column 0
    int 10h
    ret
cls ENDP

END main