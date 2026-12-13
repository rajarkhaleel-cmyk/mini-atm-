;=====================================================================
;  MINI ATM SYSTEM  -  32-bit x86 Assembly (MASM + Irvine32)
;---------------------------------------------------------------------
;  Repository : https://github.com/rajarkhaleel-cmyk/mini-atm-.git
;  Group      : Member 1 - Khaleel Ahmed
;               Member 2 - Abdullah Khan
;  Course     : Computer Organization & Assembly Language (COAL)
;  Tools      : Visual Studio + MASM (ml.exe) + Irvine32 library
;  Website    : project page with source, concept map and sample run
;---------------------------------------------------------------------
;  Work division (both members can explain the whole program):
;    Khaleel Ahmed : data section, ShowBanner, Login, FindAccount,
;                    ChangePin, GetCurOffset, ShowBalance,
;                    BalanceInquiry
;    Abdullah Khan : MenuLoop/ShowMenu, Withdraw,
;                    ShowDenominations, Deposit, LogTransaction,
;                    SessionSummary, ShowTxLine, ResetSession
;---------------------------------------------------------------------
;  Demo accounts (Account No / PIN / Opening Balance):
;     1001 / 1234 / Rs. 50,000
;     1002 / 4321 / Rs. 25,000
;     1003 / 1111 / Rs. 100,000
;=====================================================================

INCLUDE Irvine32.inc

;---------------------------------------------------------------------
; Symbolic constants (the "=" directive). Using names instead of raw
; numbers makes the code readable and easy to change in one place.
;---------------------------------------------------------------------
MAX_ATTEMPTS = 3            ; wrong PIN tries allowed before locking
MAX_TX       = 10           ; size of the session transaction log
MIN_PIN      = 1000         ; smallest valid 4-digit PIN
MAX_PIN      = 9999         ; largest valid 4-digit PIN
NOTE_UNIT    = 500          ; smallest note the ATM can dispense
MAX_WITHDRAW = 50000        ; per-transaction withdrawal limit
MAX_DEPOSIT  = 100000       ; per-transaction deposit limit
ACTIVE_FLAG  = 00000001b    ; bit 0 of a status byte = 1 means Active

;=====================================================================
.data
;=====================================================================

;----------------- Account "database" : parallel arrays --------------
; Element i of every array belongs to the same customer.
; accNumbers / accPins / accBalance are DWORDs (4 bytes each), so the
; byte offset of element i is i * 4 (i * TYPE accNumbers).
; accStatus is a BYTE array, so the byte offset of element i is i.
accNumbers DWORD 1001, 1002, 1003         ; account numbers
accPins    DWORD 1234, 4321, 1111         ; 4-digit PINs
accBalance DWORD 50000, 25000, 100000     ; balances in rupees
accStatus  BYTE  ACTIVE_FLAG, ACTIVE_FLAG, ACTIVE_FLAG  ; bit flags

; Note values for cash denominations, largest first (used with DIV)
noteValues DWORD 5000, 1000, 500

; A 16-bit machine ID. Little Endian: the value 0207h is stored in
; memory as the bytes 07h, 02h (low byte at the lower address).
atmId      WORD  0207h

;----------------- Session state (uninitialized data) ----------------
curIdx     DWORD ?                ; index of the logged-in account
txType     BYTE  MAX_TX DUP(?)    ; 'D' = deposit, 'W' = withdraw,
                                  ; 'P' = PIN change
txAmount   DWORD MAX_TX DUP(?)    ; amount of each transaction
txCount    DWORD 0                ; how many entries are in the log
totalDep   DWORD 0                ; total deposited this session
totalWdr   DWORD 0                ; total withdrawn this session
netChange  SDWORD ?               ; signed: deposits - withdrawals

;----------------- Strings (0-terminated for WriteString) ------------
lineStr      BYTE "==================================================",0
titleStr     BYTE "              MINI ATM SYSTEM  (COAL)",0
groupStr     BYTE "  Group: Khaleel Ahmed & Abdullah Khan",0
atmIdStr     BYTE "  ATM ID: ",0
accListStr   BYTE "  Accounts on this ATM:",0
accLabel     BYTE "    Account ",0
activeStr    BYTE "   [Active]",0
lockedStr    BYTE "   [LOCKED]",0

promptAcc    BYTE "Enter Account Number (0 to exit): ",0
promptPin    BYTE "Enter 4-digit PIN: ",0
msgNotFound  BYTE ">> Account not found. Please try again.",0
msgBadInput  BYTE ">> Invalid input. Please enter digits only.",0
msgIsLocked  BYTE ">> This account is LOCKED for this session.",0
msgWrongPin  BYTE ">> Wrong PIN. Attempts left: ",0
msgNowLocked BYTE ">> Too many wrong PINs. Account LOCKED.",0
msgWelcome   BYTE ">> Login successful. Welcome, account ",0

menuHead     BYTE "  Logged in: Account ",0
menu1        BYTE "  1. Balance Inquiry",0
menu2        BYTE "  2. Cash Withdrawal",0
menu3        BYTE "  3. Cash Deposit",0
menu4        BYTE "  4. Change PIN",0
menu5        BYTE "  5. Session Summary / Switch Account",0
menu6        BYTE "  6. Exit",0
promptChoice BYTE "Select an option (1-6): ",0
msgBadChoice BYTE ">> Invalid choice. Please press a key from 1 to 6.",0

msgBalance   BYTE "Current balance: Rs. ",0
msgAccount   BYTE "Account number : ",0

promptWdr    BYTE "Enter amount to withdraw (multiple of 500): Rs. ",0
msgNotPos    BYTE ">> Amount must be greater than zero.",0
msgOverLimit BYTE ">> Amount exceeds the per-transaction limit of Rs. ",0
msgNotMult   BYTE ">> Amount must be a multiple of Rs. 500.",0
msgNoFunds   BYTE ">> Insufficient balance. Transaction cancelled.",0
msgWdrOk     BYTE ">> Please collect your cash.",0
msgNotes     BYTE "Notes dispensed:",0
noteRs       BYTE "   Rs. ",0
noteTimes    BYTE " x ",0
noteEquals   BYTE " = Rs. ",0

promptDep    BYTE "Enter amount to deposit: Rs. ",0
msgDepOk     BYTE ">> Deposit successful.",0
msgTooBig    BYTE ">> Balance would overflow. Deposit rejected.",0

promptOldPin BYTE "Enter current PIN: ",0
promptNewPin BYTE "Enter new 4-digit PIN (1000-9999): ",0
promptConPin BYTE "Re-enter new PIN to confirm: ",0
msgPinWrong  BYTE ">> Current PIN is incorrect.",0
msgPinRange  BYTE ">> New PIN must be a 4-digit number (1000-9999).",0
msgPinSame   BYTE ">> New PIN must be different from the old PIN.",0
msgPinNoMatch BYTE ">> PINs do not match. PIN not changed.",0
msgPinOk     BYTE ">> PIN changed successfully.",0

sumHead      BYTE "------------- SESSION SUMMARY -------------",0
sumCount     BYTE "Transactions this session: ",0
sumNone      BYTE "  (no transactions yet)",0
sumDot       BYTE ". ",0
lblDeposit   BYTE "Deposit     Rs. ",0
lblWithdraw  BYTE "Withdrawal  Rs. ",0
lblPin       BYTE "PIN changed",0
sumTotDep    BYTE "Total deposited : Rs. ",0
sumTotWdr    BYTE "Total withdrawn : Rs. ",0
sumNetPlus   BYTE "Net change      : +Rs. ",0
sumNetMinus  BYTE "Net change      : -Rs. ",0
msgLogFull   BYTE "(Log is full: this entry is not shown in the summary.)",0
promptSwitch BYTE "Press L to log out / switch account, any other key to go back: ",0
msgLoggedOut BYTE ">> Logged out. Card ejected.",0
msgGoodbye   BYTE "Thank you for using Mini ATM. Goodbye!",0

;=====================================================================
.code
;=====================================================================

;---------------------------------------------------------------------
; main
; Program entry point. Shows the banner, logs a user in, runs the
; menu, and repeats when the user switches account.
;---------------------------------------------------------------------
main PROC
LoginAgain:
    call ShowBanner             ; title + list of accounts
    call Login                  ; EAX = 1 logged in, 0 = user wants exit
    cmp  eax, 0
    je   ExitProgram            ; ZF=1 -> user entered 0 -> quit

    call ResetSession           ; clear the log for the new user
    call MenuLoop               ; EAX = 1 switch account, 0 = exit
    cmp  eax, 1
    je   LoginAgain             ; go back to login for another card

ExitProgram:
    call Crlf
    mov  edx, OFFSET msgGoodbye
    call WriteString
    call Crlf
    exit                        ; Irvine32 macro -> ExitProcess
main ENDP

;---------------------------------------------------------------------
; ShowBanner
; Clears the screen, prints the title, the ATM ID, and every account
; with its Active/Locked status (walks two arrays with pointers).
; Receives: nothing      Returns: nothing
;---------------------------------------------------------------------
ShowBanner PROC
    push eax
    push ecx
    push edx
    push esi
    push edi

    call Clrscr
    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf
    mov  edx, OFFSET titleStr
    call WriteString
    call Crlf
    mov  edx, OFFSET groupStr
    call WriteString
    call Crlf

    ; ATM ID is a WORD: clear EAX first, then load into AX (16-bit)
    mov  edx, OFFSET atmIdStr
    call WriteString
    xor  eax, eax               ; EAX = 0 (XOR a register with itself)
    mov  ax, atmId              ; AX = 0207h, upper half stays 0
    call WriteHex               ; prints 00000207
    call Crlf

    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf
    mov  edx, OFFSET accListStr
    call WriteString
    call Crlf

    ; Walk both arrays with pointers (indirect addressing)
    mov  ecx, LENGTHOF accNumbers   ; ECX = 3 -> loop counter
    mov  esi, OFFSET accNumbers     ; ESI -> first DWORD
    mov  edi, OFFSET accStatus      ; EDI -> first BYTE
ListLoop:
    mov  edx, OFFSET accLabel
    call WriteString
    mov  eax, [esi]                 ; indirect: value ESI points to
    call WriteDec

    mov  al, [edi]                  ; status byte of this account
    and  al, ACTIVE_FLAG            ; keep only bit 0 (ZF=1 if 0)
    jz   ListLocked
    mov  edx, OFFSET activeStr
    jmp  ListPrint
ListLocked:
    mov  edx, OFFSET lockedStr
ListPrint:
    call WriteString
    call Crlf

    add  esi, TYPE accNumbers       ; next DWORD (+4 bytes)
    add  edi, TYPE accStatus        ; next BYTE  (+1 byte)
    loop ListLoop                   ; ECX--, repeat while ECX != 0

    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf

    pop  edi
    pop  esi
    pop  edx
    pop  ecx
    pop  eax
    ret
ShowBanner ENDP

;---------------------------------------------------------------------
; Login
; Asks for an account number and PIN. Allows MAX_ATTEMPTS PIN tries,
; then locks the account (clears its ACTIVE bit) for this session.
; Receives: nothing
; Returns : EAX = 1 if login succeeded (curIdx is set)
;           EAX = 0 if the user entered 0 to exit
;---------------------------------------------------------------------
Login PROC
    push ebx
    push ecx
    push edx
    push esi

AskAccount:
    call Crlf
    mov  edx, OFFSET promptAcc
    call WriteString
    call ReadInt                ; EAX = number typed, OF=1 if invalid
    jo   AccBadInput            ; not a number
    cmp  eax, 0
    je   LoginQuit              ; 0 means "exit program"

    call FindAccount            ; EAX = index, or -1 if not found
    cmp  eax, -1
    je   AccNotFound
    mov  ebx, eax               ; EBX = index of this account

    ; Is the account still active? Test bit 0 of its status byte.
    mov  al, accStatus[ebx]     ; indexed addressing on a BYTE array
    and  al, ACTIVE_FLAG
    jz   AccLocked              ; bit 0 = 0 -> locked

    ; ---- PIN check with a limited number of attempts ----
    mov  esi, ebx
    shl  esi, 2                 ; ESI = index * 4 (DWORD offset)
    mov  ecx, MAX_ATTEMPTS      ; ECX = attempts remaining
AskPin:
    mov  edx, OFFSET promptPin
    call WriteString
    call ReadInt
    jo   PinWrong               ; non-numeric input counts as wrong
    cmp  eax, accPins[esi]      ; compare with stored PIN
    je   PinOk

PinWrong:
    dec  ecx                    ; one attempt used
    jz   LockAccount            ; ZF=1 -> no attempts left
    mov  edx, OFFSET msgWrongPin
    call WriteString
    mov  eax, ecx
    call WriteDec
    call Crlf
    jmp  AskPin

LockAccount:
    ; Clear bit 0 using NOT + AND:  mask = NOT 00000001b = 11111110b
    mov  al, ACTIVE_FLAG
    not  al                     ; AL = 11111110b
    and  accStatus[ebx], al     ; bit 0 -> 0, other bits unchanged
    mov  edx, OFFSET msgNowLocked
    call WriteString
    call Crlf
    jmp  AskAccount

PinOk:
    mov  curIdx, ebx            ; remember who is logged in
    mov  edx, OFFSET msgWelcome
    call WriteString
    mov  eax, accNumbers[esi]
    call WriteDec
    call Crlf
    call WaitMsg
    mov  eax, 1                 ; return "success"
    jmp  LoginDone

AccBadInput:
    mov  edx, OFFSET msgBadInput
    call WriteString
    call Crlf
    jmp  AskAccount
AccNotFound:
    mov  edx, OFFSET msgNotFound
    call WriteString
    call Crlf
    jmp  AskAccount
AccLocked:
    mov  edx, OFFSET msgIsLocked
    call WriteString
    call Crlf
    jmp  AskAccount

LoginQuit:
    mov  eax, 0                 ; return "exit"
LoginDone:
    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    ret
Login ENDP

;---------------------------------------------------------------------
; FindAccount
; Linear search of accNumbers using a conditional loop (LOOPNE).
; Receives: EAX = account number to search for
; Returns : EAX = index (0..n-1) if found, otherwise -1
;---------------------------------------------------------------------
FindAccount PROC
    push ebx
    push ecx

    mov  ecx, LENGTHOF accNumbers   ; number of elements
    mov  ebx, -1                    ; index starts before element 0
SearchLoop:
    inc  ebx                        ; next index
    cmp  eax, accNumbers[ebx * TYPE accNumbers]  ; scaled indexing
    loopne SearchLoop               ; ECX--, repeat if ECX!=0 AND ZF=0
    jne  NotFoundRet                ; ZF still from CMP: 0 = no match

    mov  eax, ebx                   ; found: return index
    jmp  FindDone
NotFoundRet:
    mov  eax, -1
FindDone:
    pop  ecx
    pop  ebx
    ret
FindAccount ENDP

;---------------------------------------------------------------------
; GetCurOffset
; Turns the logged-in account index into a DWORD byte offset.
; Receives: nothing (uses curIdx)
; Returns : ESI = curIdx * 4
;---------------------------------------------------------------------
GetCurOffset PROC
    mov  esi, curIdx
    shl  esi, 2                 ; shift left 2 = multiply by 4
    ret
GetCurOffset ENDP

;---------------------------------------------------------------------
; ResetSession
; Clears the transaction log and totals for a newly logged-in user.
;---------------------------------------------------------------------
ResetSession PROC
    mov  txCount, 0
    mov  totalDep, 0
    mov  totalWdr, 0
    ret
ResetSession ENDP

;---------------------------------------------------------------------
; ShowMenu
; Clears the screen and prints the main menu.
;---------------------------------------------------------------------
ShowMenu PROC
    push eax
    push edx
    push esi

    call Clrscr
    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf
    mov  edx, OFFSET menuHead
    call WriteString
    call GetCurOffset
    mov  eax, accNumbers[esi]
    call WriteDec
    call Crlf
    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf

    mov  edx, OFFSET menu1
    call WriteString
    call Crlf
    mov  edx, OFFSET menu2
    call WriteString
    call Crlf
    mov  edx, OFFSET menu3
    call WriteString
    call Crlf
    mov  edx, OFFSET menu4
    call WriteString
    call Crlf
    mov  edx, OFFSET menu5
    call WriteString
    call Crlf
    mov  edx, OFFSET menu6
    call WriteString
    call Crlf
    mov  edx, OFFSET lineStr
    call WriteString
    call Crlf
    mov  edx, OFFSET promptChoice
    call WriteString

    pop  esi
    pop  edx
    pop  eax
    ret
ShowMenu ENDP

;---------------------------------------------------------------------
; MenuLoop
; Shows the menu, reads one key, and dispatches to the right feature.
; Loops until the user exits or switches account.
; Receives: nothing
; Returns : EAX = 1 to switch account, EAX = 0 to exit the program
;---------------------------------------------------------------------
MenuLoop PROC
    push edx

MenuTop:
    call ShowMenu
    call ReadChar               ; AL = ASCII code of the key pressed
    call WriteChar              ; echo the key
    call Crlf
    call Crlf
    sub  al, '0'                ; ASCII '1'..'6' -> number 1..6

    ; Range check with UNSIGNED jumps: anything outside 1..6 is bad
    cmp  al, 1
    jb   BadChoice              ; below 1 (CF=1)
    cmp  al, 6
    ja   BadChoice              ; above 6

    cmp  al, 1
    je   DoBalance
    cmp  al, 2
    je   DoWithdraw
    cmp  al, 3
    je   DoDeposit
    cmp  al, 4
    je   DoChangePin
    cmp  al, 5
    je   DoSummary
    jmp  DoExit                 ; only 6 is left

DoBalance:
    call BalanceInquiry
    jmp  PauseMenu
DoWithdraw:
    call Withdraw
    jmp  PauseMenu
DoDeposit:
    call Deposit
    jmp  PauseMenu
DoChangePin:
    call ChangePin
    jmp  PauseMenu
DoSummary:
    call SessionSummary         ; EAX = 1 if user pressed L
    cmp  eax, 1
    je   SwitchAccount
    jmp  MenuTop                ; SessionSummary already paused
BadChoice:
    mov  edx, OFFSET msgBadChoice
    call WriteString
    call Crlf
PauseMenu:
    call Crlf
    call WaitMsg                ; "Press any key to continue..."
    jmp  MenuTop

SwitchAccount:
    mov  edx, OFFSET msgLoggedOut
    call WriteString
    call Crlf
    call WaitMsg
    mov  eax, 1                 ; return "switch account"
    jmp  MenuDone
DoExit:
    mov  eax, 0                 ; return "exit program"
MenuDone:
    pop  edx
    ret
MenuLoop ENDP

;---------------------------------------------------------------------
; ShowBalance
; Prints "Current balance: Rs. N" for the logged-in account.
;---------------------------------------------------------------------
ShowBalance PROC
    push eax
    push edx
    push esi

    call GetCurOffset
    mov  edx, OFFSET msgBalance
    call WriteString
    mov  eax, accBalance[esi]   ; indexed addressing
    call WriteDec
    call Crlf

    pop  esi
    pop  edx
    pop  eax
    ret
ShowBalance ENDP

;---------------------------------------------------------------------
; BalanceInquiry   (Menu option 1)
; Shows the account number and its current balance.
;---------------------------------------------------------------------
BalanceInquiry PROC
    push eax
    push edx
    push esi

    call GetCurOffset
    mov  edx, OFFSET msgAccount
    call WriteString
    mov  eax, accNumbers[esi]
    call WriteDec
    call Crlf
    call ShowBalance

    pop  esi
    pop  edx
    pop  eax
    ret
BalanceInquiry ENDP

;---------------------------------------------------------------------
; Withdraw   (Menu option 2)
; Validates the amount (positive, within limit, multiple of 500,
; enough balance), subtracts it with SUB, logs it, shows the notes
; dispensed and the remaining balance.
;---------------------------------------------------------------------
Withdraw PROC
    push eax
    push ebx
    push ecx
    push edx
    push esi

    call ShowBalance
    mov  edx, OFFSET promptWdr
    call WriteString
    call ReadInt                ; EAX = amount (signed)
    jo   WdrBadInput

    cmp  eax, 0
    jle  WdrNotPositive         ; signed jump: rejects 0 and negatives
    cmp  eax, MAX_WITHDRAW
    jg   WdrOverLimit

    ; Must be a multiple of NOTE_UNIT: check remainder of a division
    mov  ebx, eax               ; save amount (DIV overwrites EAX)
    mov  edx, 0                 ; EDX:EAX is the dividend -> clear EDX
    mov  ecx, NOTE_UNIT
    div  ecx                    ; EAX = quotient, EDX = remainder
    cmp  edx, 0
    jne  WdrNotMultiple
    mov  eax, ebx               ; restore amount

    call GetCurOffset
    cmp  eax, accBalance[esi]
    ja   WdrNoFunds             ; unsigned: amount > balance

    sub  accBalance[esi], eax   ; balance = balance - amount
    add  totalWdr, eax          ; session total

    ; log the transaction: AL = type, EBX = amount
    mov  ebx, eax
    mov  al, 'W'
    call LogTransaction

    mov  edx, OFFSET msgWdrOk
    call WriteString
    call Crlf
    mov  eax, ebx               ; EAX = amount for ShowDenominations
    call ShowDenominations
    call ShowBalance
    jmp  WdrDone

WdrBadInput:
    mov  edx, OFFSET msgBadInput
    jmp  WdrError
WdrNotPositive:
    mov  edx, OFFSET msgNotPos
    jmp  WdrError
WdrNotMultiple:
    mov  edx, OFFSET msgNotMult
    jmp  WdrError
WdrNoFunds:
    mov  edx, OFFSET msgNoFunds
    jmp  WdrError
WdrOverLimit:
    mov  edx, OFFSET msgOverLimit
    call WriteString
    mov  eax, MAX_WITHDRAW
    call WriteDec
    call Crlf
    jmp  WdrDone
WdrError:
    call WriteString            ; EDX already points to the message
    call Crlf
WdrDone:
    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    pop  eax
    ret
Withdraw ENDP

;---------------------------------------------------------------------
; ShowDenominations
; Breaks an amount into 5000 / 1000 / 500 notes using DIV.
; For each note: count = amount / note (EAX), rest = remainder (EDX).
; Receives: EAX = amount (a multiple of 500)
;---------------------------------------------------------------------
ShowDenominations PROC
    push eax
    push ebx
    push ecx
    push edx
    push esi

    mov  edx, OFFSET msgNotes
    call WriteString
    call Crlf

    mov  ecx, LENGTHOF noteValues   ; 3 note types
    mov  esi, 0                     ; byte offset into noteValues
NoteLoop:
    mov  edx, 0                     ; clear high half of dividend
    div  noteValues[esi]            ; EAX = notes, EDX = remainder
    cmp  eax, 0
    je   NextNote                   ; none of this note -> skip

    mov  ebx, eax                   ; EBX = note count
    push edx                        ; save remainder (MUL uses EDX)
    mov  edx, OFFSET noteRs
    call WriteString
    mov  eax, noteValues[esi]
    call WriteDec                   ; "Rs. 5000"
    mov  edx, OFFSET noteTimes
    call WriteString
    mov  eax, ebx
    call WriteDec                   ; " x 3"
    mov  edx, OFFSET noteEquals
    call WriteString
    mul  noteValues[esi]            ; EDX:EAX = count * note value
    call WriteDec                   ; " = Rs. 15000"
    call Crlf
    pop  edx                        ; restore remainder

NextNote:
    mov  eax, edx                   ; remainder is the new amount
    add  esi, TYPE noteValues       ; next note (+4 bytes)
    loop NoteLoop

    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    pop  eax
    ret
ShowDenominations ENDP

;---------------------------------------------------------------------
; Deposit   (Menu option 3)
; Validates a positive amount within the limit, adds it with ADD,
; logs it and shows the new balance.
;---------------------------------------------------------------------
Deposit PROC
    push eax
    push ebx
    push edx
    push esi

    call ShowBalance
    mov  edx, OFFSET promptDep
    call WriteString
    call ReadInt
    jo   DepBadInput
    cmp  eax, 0
    jle  DepNotPositive         ; 0 or negative -> reject
    cmp  eax, MAX_DEPOSIT
    jg   DepOverLimit

    call GetCurOffset
    mov  ebx, accBalance[esi]   ; work on a copy first
    add  ebx, eax               ; new balance
    jb   DepTooBig              ; JB jumps when CF=1 (unsigned carry)
    mov  accBalance[esi], ebx   ; safe: store new balance
    add  totalDep, eax

    mov  ebx, eax               ; EBX = amount for the log
    mov  al, 'D'
    call LogTransaction

    mov  edx, OFFSET msgDepOk
    call WriteString
    call Crlf
    call ShowBalance
    jmp  DepDone

DepBadInput:
    mov  edx, OFFSET msgBadInput
    jmp  DepError
DepNotPositive:
    mov  edx, OFFSET msgNotPos
    jmp  DepError
DepTooBig:
    mov  edx, OFFSET msgTooBig
    jmp  DepError
DepOverLimit:
    mov  edx, OFFSET msgOverLimit
    call WriteString
    mov  eax, MAX_DEPOSIT
    call WriteDec
    call Crlf
    jmp  DepDone
DepError:
    call WriteString
    call Crlf
DepDone:
    pop  esi
    pop  edx
    pop  ebx
    pop  eax
    ret
Deposit ENDP

;---------------------------------------------------------------------
; ChangePin   (Menu option 4)
; Checks the current PIN, reads a new 4-digit PIN, makes sure it is
; different (XOR) and confirmed, then stores it with XCHG.
;---------------------------------------------------------------------
ChangePin PROC
    push eax
    push ebx
    push edx
    push esi

    call GetCurOffset

    mov  edx, OFFSET promptOldPin
    call WriteString
    call ReadInt
    jo   CpWrongOld
    cmp  eax, accPins[esi]
    jne  CpWrongOld

    mov  edx, OFFSET promptNewPin
    call WriteString
    call ReadInt
    jo   CpBadRange
    cmp  eax, MIN_PIN
    jl   CpBadRange             ; less than 1000 -> not 4 digits
    cmp  eax, MAX_PIN
    jg   CpBadRange             ; more than 9999 -> not 4 digits
    mov  ebx, eax               ; EBX = new PIN

    ; XOR of two equal numbers is 0, so ZF=1 means "same PIN"
    xor  eax, accPins[esi]
    jz   CpSame

    mov  edx, OFFSET promptConPin
    call WriteString
    call ReadInt
    jo   CpNoMatch
    cmp  eax, ebx
    jne  CpNoMatch

    xchg ebx, accPins[esi]      ; store new PIN, EBX = old PIN
    mov  ebx, 0                 ; amount 0 for a PIN change entry
    mov  al, 'P'
    call LogTransaction
    mov  edx, OFFSET msgPinOk
    jmp  CpPrint

CpWrongOld:
    mov  edx, OFFSET msgPinWrong
    jmp  CpPrint
CpBadRange:
    mov  edx, OFFSET msgPinRange
    jmp  CpPrint
CpSame:
    mov  edx, OFFSET msgPinSame
    jmp  CpPrint
CpNoMatch:
    mov  edx, OFFSET msgPinNoMatch
CpPrint:
    call WriteString
    call Crlf

    pop  esi
    pop  edx
    pop  ebx
    pop  eax
    ret
ChangePin ENDP

;---------------------------------------------------------------------
; LogTransaction
; Appends one entry to the session log (two parallel arrays).
; Receives: AL = type ('D', 'W' or 'P'), EBX = amount
;---------------------------------------------------------------------
LogTransaction PROC
    push edx
    push esi

    mov  esi, txCount           ; next free slot
    cmp  esi, MAX_TX
    jae  LogIsFull              ; log full -> do not write past it

    mov  txType[esi], al                        ; BYTE array: offset = i
    mov  txAmount[esi * TYPE txAmount], ebx     ; DWORD array: i * 4
    inc  txCount
    jmp  LogDone

LogIsFull:
    mov  edx, OFFSET msgLogFull
    call WriteString
    call Crlf
LogDone:
    pop  esi
    pop  edx
    ret
LogTransaction ENDP

;---------------------------------------------------------------------
; ShowTxLine
; Prints one line of the session log, e.g. "2. Withdrawal  Rs. 1500"
; Receives: ESI = log index, EBX = line number to print
;---------------------------------------------------------------------
ShowTxLine PROC
    push eax
    push edx

    mov  edx, OFFSET sumDot
    mov  eax, ebx
    call WriteDec               ; "2"
    call WriteString            ; ". "

    mov  al, txType[esi]
    cmp  al, 'D'
    je   TxDeposit
    cmp  al, 'W'
    je   TxWithdraw

    mov  edx, OFFSET lblPin     ; 'P' -> no amount to print
    call WriteString
    jmp  TxEnd

TxDeposit:
    mov  edx, OFFSET lblDeposit
    jmp  TxAmountOut
TxWithdraw:
    mov  edx, OFFSET lblWithdraw
TxAmountOut:
    call WriteString
    mov  eax, txAmount[esi * TYPE txAmount]
    call WriteDec
TxEnd:
    call Crlf

    pop  edx
    pop  eax
    ret
ShowTxLine ENDP

;---------------------------------------------------------------------
; SessionSummary   (Menu option 5)
; Lists every logged transaction with a LOOP, shows totals and the
; signed net change, then offers to log out / switch account.
; Returns: EAX = 1 if the user pressed L (switch), otherwise 0
;---------------------------------------------------------------------
SessionSummary PROC
    push ebx
    push ecx
    push edx
    push esi

    mov  edx, OFFSET sumHead
    call WriteString
    call Crlf
    mov  edx, OFFSET sumCount
    call WriteString
    mov  eax, txCount
    call WriteDec
    call Crlf

    mov  ecx, txCount           ; loop once per logged transaction
    jecxz SumNoTx               ; ECX = 0 -> skip the loop entirely
    mov  esi, 0                 ; log index
    mov  ebx, 1                 ; line number shown to the user
SumLoop:
    call ShowTxLine
    inc  esi
    inc  ebx
    loop SumLoop
    jmp  SumTotals

SumNoTx:
    mov  edx, OFFSET sumNone
    call WriteString
    call Crlf

SumTotals:
    call Crlf
    mov  edx, OFFSET sumTotDep
    call WriteString
    mov  eax, totalDep
    call WriteDec
    call Crlf
    mov  edx, OFFSET sumTotWdr
    call WriteString
    mov  eax, totalWdr
    call WriteDec
    call Crlf

    ; Signed net change = deposits - withdrawals (can be negative)
    mov  eax, totalDep
    sub  eax, totalWdr
    mov  netChange, eax
    cmp  eax, 0
    jl   NetNegative            ; signed less-than -> loss
    mov  edx, OFFSET sumNetPlus
    jmp  NetPrint
NetNegative:
    neg  eax                    ; two's complement -> positive size
    mov  edx, OFFSET sumNetMinus
NetPrint:
    call WriteString
    call WriteDec
    call Crlf
    call ShowBalance

    ; Offer to switch account
    call Crlf
    mov  edx, OFFSET promptSwitch
    call WriteString
    call ReadChar               ; AL = key
    call WriteChar
    call Crlf
    or   al, 00100000b          ; set bit 5 -> 'L' becomes 'l'
    cmp  al, 'l'
    je   SumSwitch
    mov  eax, 0                 ; stay logged in
    jmp  SumDone
SumSwitch:
    mov  eax, 1                 ; log out / switch account
SumDone:
    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    ret
SessionSummary ENDP

END main
