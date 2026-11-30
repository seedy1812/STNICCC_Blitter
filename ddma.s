DMA_QuickInit:
	ld      hl,DDMA_Start
	ld      bc,256*(DDMA_End - DDMA_Start)+DMA_PORT
	otir
	ret

CLS:
	border 7
	ld a, 0
	call dma_cls
	border 0

	ret

dma_cls:
;	my_break
	; transfer the DMA "program" to the port
	push hl
	push bc

    ld (CLSDMA_COLOUR),a

	ld bc,0
	ld (CLSDMA_X),bc
	ld a,b
	ld (CLSDMA_Y),a

	ld bc,256 / (HALF_WIDTH+1)
	ld (CLSDMA_ROW_LENGTH),bc

if LAYER_2_320 == 0
if(HALF_HEIGHT == 1)
	ld bc,200 / (HALF_HEIGHT+1)
else
	ld bc,192 / (HALF_HEIGHT+1)
endif
else
	ld bc,320 / (HALF_HEIGHT+1)
endif
	ld (CLSDMA_NUM_ROWS),bc

	ld      hl,CLSDMA_Start
	ld      b,CLSDMA_End - CLSDMA_Start
	ld      c,DMA_PORT
	otir
	pop bc
	pop hl
	ret

	
dma_fill:
;	my_break
	; transfer the DMA "program" to the port
	push hl
	push bc

	ld      hl,CLSDMA_Start
	ld      b,CLSDMA_End - CLSDMA_Start
	ld      c,DMA_PORT
	otir
	pop bc
	pop hl
	ret


; $DF mode flags
_DMA_PHYSICAL    equ %00000001       ; 24-bit physical addresses, no paging
_DMA_TWO_D       equ %00000010       ; rows, with a stride on each side
_DMA_TRANSPARENT equ %00000100       ; don't write the transparent byte ($F3)
_DMA_FILL        equ %00001000       ; write the fill value ($F7), read nothing
_DMA_XY          equ %00010000       ; Layer 2 X,Y destination follows
_DMA_HIDDEN      equ %00100000       ; with XY: the screen in NextReg $13


DDMA_Start:
	db $83,$c3

	db $05                      ; WR0: A to B (fill mode never reads port A)
    db $54,%10					; WR1: memory, increment
	db $50,%10                  	; WR2: memory, increment
    db $A1                      ; WR4: continuous, port B address follows

	db $82                      ; WR5: stop at the end

	db $cf                     	; R6 - Load

DDMA_END:


CLSDMA_Start:
	db $83

	db $e3						; row length all 256 bytes across
CLSDMA_ROW_LENGTH:
	dw 256

	db $e7						; num rows = 192
CLSDMA_NUM_ROWS:
	dw 192

CLSDMA_COLOUR: equ *+1
	db $f7, 1					; set fill colour

	db $df,_DMA_PHYSICAL|_DMA_TWO_D|_DMA_FILL|_DMA_XY|_DMA_HIDDEN
CLSDMA_X:
	dw 0
CLSDMA_Y:
	db 0

	db      $cf                 ; R6 - Load
	db      $87  				; R6 - enable DMA;
CLSDMA_End:


;//////////////////////////////////////////////////////////////////////////
;//////////////////////////////////////////////////////////////////////////
;//////////////////////////////////////////////////////////////////////////
;//////////////////////////////////////////////////////////////////////////

AltFilledPoly
	; set the defaults ,  colour and 0 (1) rows

	ld de, (min_max_y)
	inc e

	ld hl,1
	ld (CLSDMA_NUM_ROWS),hl

	ld a,(_colour)
	ld (CLSDMA_COLOUR),a

 	ld h, HI(Vector_Table_X1)
	ld l,d				; d is 8 bit so can cheat

	ld a,d
	add a,a
	ld (CLSDMA_Y),a

if LAYER_2_320 == 0
	ld a,192-1
	cp d
	ret c

	ld a,191
	cp e
	jr nc,.on_screen
	ld e,192
.on_screen

endif


.next_line:
	ld c,(hl)		; start/min x

	inc h
if LAYER_2_320 == 1
	inc h			; 512 wide table
endif
	ld a,(hl)		; end/max x
	dec h
if LAYER_2_320 == 1
	dec h			; 512 wide table
endif


;; just in case the start and end are thee wrong waay around
	cp c
	jr nc,.no_swap
	ld b,c
	ld c,a
	ld a,b
.no_swap:

if LAYER_2_320 == 0

	ld b,0
	ld (CLSDMA_X),bc

	sub c
	ld c,a
	inc bc
	ld (CLSDMA_ROW_LENGTH),bc

	ld a,d
	ld (CLSDMA_Y),a
else
	push bc

	ld b,0
	sub c
	ld c,a
	inc bc
	ld (CLSDMA_ROW_LENGTH),bc

; flip the x and y

	pop bc

	ld a,c
	ld (CLSDMA_Y),a

	ld c,d
	ld b,0
	ld (CLSDMA_X),bc

endif

	call dma_fill
.quiet:

	inc d		;; move onto next scan line

	ld a, e		;; compare against max y
	cp d		; if no carry then we have lines left to draw
	jr z,.exit

	inc hl		;; next psna in the table - current 8 bit so could use inc l
	jr .next_line
.exit:
	ret


COPY:
	; transfer the DMA "program" to the port
	push hl
	push bc
	push af

	ld a,(first_layer_2_page)

	call convert_page_to_physical
	ld (COPYDMA_ADDR_A23_16),a
	ld (COPYDMA_ADDR_A15_0),hl


	ld a,(first_layer_2_page)
	call convert_page_to_physical
	ld (COPYDMA_ADDR_B23_16),a
	ld (COPYDMA_ADDR_B15_0),hl


	ld      hl,COPYDMA_Start
	ld      b,COPYDMA_End - COPYDMA_Start
	ld      c,DMA_PORT
	otir
	pop af
	pop bc
	pop hl
	ret

convert_page_to_physical:
	ld d,a 
	ld e,$40
	mul

	ld a,$04
	add a,d
	ld h,e
	ld l,0
	ret




COPYDMA_Start:
    db $83                  ; stop
    db $7D                      ; WR0: A to B, port A address, length
COPYDMA_ADDR_A15_0:
    dw $8000                    ;   bits 15:0 of A= Source
    dw 0                        ;   length: not used in 2D
    db $54,%10						; WR1: memory, increment
	db $50,%10                  	; WR2: memory, increment
    db $AD                      ; WR4: continuous, port B address follows
COPYDMA_ADDR_B15_0:
    dw $4000                    ;   bits 15:0 of B = Dest
    db $82                      ; WR5: stop at the end
    db $D7
COPYDMA_ADDR_A23_16:
	db $07                  ; port A bits 23:16
    db $DB
COPYDMA_ADDR_B23_16:
	db $06                  ; port B bits 23:16
    db $E3
	dw 16384           ; row length: 16K
    db $E7 
COPYDMA_NUM_ROWS:
if LAYER_2_320 == 1
	dw 3               ; rows: 5 = 320 , 3 = 192
else
	dw 5
endif
    db $EB
	dw 16384           ; port A stride
    db $EF
	dw 16384           ; port B stride
    db $DF,_DMA_PHYSICAL|_DMA_TWO_D
    db $CF,$87                  ; load, go
COPYDMA_End:
