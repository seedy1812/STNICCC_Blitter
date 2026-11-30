FILL_COLOUR equ 1

CLS:
	border 7
	ld a,0
	ld (CLSDMA_SOURCEVALUE),a

    ld bc,$123b  
	ld hl,ex_page 

	set_screen_page_ex 0
	set_screen_page_ex_have_bc_hl 0

	call dma_cls
if CLS_COLOURS == 1
	ld a,1
	ld (CLSDMA_SOURCEVALUE),a
endif
	inc_screen_page_ex_have_bc_hl
	call dma_cls

if CLS_COLOURS == 1
	ld a,2
	ld (CLSDMA_SOURCEVALUE),a
endif
	inc_screen_page_ex_have_bc_hl
	call dma_cls

if LAYER_2_320 == 1


if CLS_COLOURS == 1
	ld a,3
	ld (CLSDMA_SOURCEVALUE),a

endif
	inc_screen_page_ex_have_bc_hl
	call dma_cls

if CLS_COLOURS == 1
	ld a,4
	ld (CLSDMA_SOURCEVALUE),a
endif
	inc_screen_page_ex_have_bc_hl
	call dma_cls

endif
	set_screen_page_ex_have_bc 0

	border 0

	ret


dma_cls:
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

CLSDMA_SourceValue:  db 0

    
CLSDMA_Start:
	db $83
	db  %01111101                           ; R0-Transfer mode, A -> B
	dw  CLSDMA_SourceValue                 ; R0-Port A, Start address (source)
	dw  $4000                                           ; R0-Block length

	db  %00100100                    ; R1 - A fixed memory

	db  %00010000                    ; R2 - B incrementing memory

	db      %10101101                 ; R4-Continuous
	dw      $0000                     ; R4-Block Address

	db      $cf                                                     ; R6 - Load
	db      $87                                                     ; R6 - enable DMA;
CLSDMA_End:


if DMA_QUICK == 0
;------------------------------------------------------------------------------
; de = dest, a = fill value, bc = lenth
;------------------------------------------------------------------------------
DMAFill
	exx
    ld	hl,DMA_FILL_START
    ld	bc,256*(DMA_FILL_END-DMA_FILL_START) + DMA_PORT
    otir
	exx
    ret


DMA_FILL_START:
        db $83
        db  %01111101                           ; R0-Transfer mode, A -> B
        dw  DMACCode_SourceValue                 ; R0-Port A, Start address (source)
DMACLength:
        dw  $0000                               ; R0-Block length

        db  %00100100                    ; R1 - A fixed memory
        db  %00010000                    ; R2 - B incrementing memory
        db  %10101101                 ; R4-Continuous
DMACDest:
        dw      $0000                     ; R4-Block Address

        db      $cf                                                     ; R6 - Load
        db      $87                                                     ; R6 - enable DMA;
DMA_FILL_END:

else

DMA_QuickInit
	exx
    ld	hl,DMA_FILL_QuickInit
    ld	c,DMA_PORT
    outi
    outi
    outi
    outi
    outi
    outi
    outi
	exx
    ret

DMA_QuickFill:
	exx
    ld	hl,DMA_FILL_QuickFill
    ld	c,DMA_PORT
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
	exx
    ret


DMA_FILL_QuickInit:
	db $83 ; dma disable
	db %0011101 ; Transfer , port a-> B , ,Port A is memory
	dw DMACCode_SourceValue ; WR0-Port A, Start address (source)
	db %00100100 ;WR1 - Port A address is fixed
	db %00010000 ;WR2 - Port B address increments
	db $cf ;WR6 - Load                                                    ; R6 - enable DMA;
DMA_FILL_QuickInit_End:

DMA_FILL_QuickFill:
	db $83 ; dma disable
	db %01100101 ; Transfer , port a-> B , port a start ()l+h) , block length (l+h)
DMACLength:
	dw 0
	db %10101101 ; WR4 continous mode , d3,d2 = port b /dest address
DMACDest:
	dw 0
	db $cf ; WR6 - Load
	db $87 ; enable DMA  
DMA_FILL_QuickFill_End:

endif

AltFilledPoly

	ld a,(_colour)
if FILL_PATTERN == 1
	call CPU_FILL_SET_COLOUR
else
	ld (DMACCode_SourceValue),a
endif

	ld de, (min_max_y)
	inc e

;	ld a, 255
;	cp e
;	jr nz,.Fine
;	my_break
;.Fine:

; get addr of ymin coords
 	ld h, HI(Vector_Table_X1)
	ld l,d				; d is 8 bit so can cheat

if LAYER_2_320 == 0
	ld a,192-1
	cp d
	ret c
endif

	; quick force to set the initial page
	ld a ,~63
	and d		; a = 0,64,128,192

	ld c,a
	set_screen_page_a_ex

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

	ld iyl,a
	sub c			; end-start

	ld iyh,c
	ld c,a


	cp 16
;	jr nc,.dma_draw
	jr .dma_draw



	push hl
	push de
	push de

	ld d,0
	inc a
	add a,a
	ld e,a
	ld hl,.cpu_draw_end
	sbc hl,de


	pop af
	and 63
	ld d,a		; bis line in 16 page - if 0 then its new page
	ld e,iyh

	ld a,(DMACCode_SourceValue)

	jp (hl)

.dma_draw

	ld b ,0
	inc bc
if FILL_PATTERN == 1
	ld (CPU_FILL_LENGTH),bc
else
	ld (DMACLength),bc
endif
	ld c,iyh


	ld a,63
	and d
	ld b,a		; bis line in 16 page - if 0 then its new page

if 0
	push af
	ld a,1
	ld (DMACCode_SourceValue),a
	or a
	jr z,.err
	cp 7
	jr c,.fine
.err:
	my_break
.fine:
	pop af
endif

if FILL_PATTERN == 1
	ld (CPU_FILL_DESTINATION),bc
else
	ld (DMACDest),bc
endif
	Fill_DMA	

.continue:

if LAYER_2_320 == 0
	ld a,192-1	;; if 256 high then quit after 192 lines - off end of screen
	cp d
	ret z
endif

	inc d		;; move onto next scan line

	ld a, e		;; compare against max y
	cp d		; if no carry then we have lines left to draw
	jr z,.exit


	inc hl		;; next psna in the table - current 8 bit so could use inc l

	
	ld a,63
	and d
	jr nz,.next_line

	inc_screen_page_ex
	jr  .next_line;
.exit:
	cp 255
	ret nz
	ret
.cpu_draw

	CPU_WRITE_PIXEL_32
.cpu_draw_end	
	pop de
	pop hl	
	jr .continue


dma_copy:
	; transfer the DMA "program" to the port
	push hl
	push bc
	ld      hl,COPYDMA_Start
	ld      b,COPYDMA_End - COPYDMA_Start
	ld      c,DMA_PORT
	otir
	pop bc
	pop hl
	ret

COPY:
    ld bc,$123b  
	ld hl,ex_page 
	
	set_screen_page_ex_have_bc_hl 0
	set_screen_page_ex_have_bc 0
	call dma_copy

	inc_screen_page_ex_have_bc_hl
	set_background_screen_macro 1
	call dma_copy

	inc_screen_page_ex_have_bc_hl
	set_background_screen_macro 2
	call dma_copy

if LAYER_2_320 == 1

	inc_screen_page_ex_have_bc_hl
	set_background_screen_macro 3
	call dma_copy

	inc_screen_page_ex_have_bc_hl
	set_background_screen_macro 4
	call dma_copy
	set_background_screen_macro 0
endif
	set_screen_page_ex_have_bc 0

	call reset_background

	ret

	

COPYDMA_Start:
	db $83
	db  %01111101                           ; R0-Transfer mode, A -> B
	dw  $4000                 				; R0-Port A, Start address (source)
	dw  $4000                               ; R0-Block length

	db  %00010100                    ; R1 - A fixed memory
;        db  %01010100                    ; R1 - A incrementing memory

	db  %00010000                    ; R2 - B incrementing memory

	db      %10101101                 ; R4-Continuous
	dw      $0000                     ; R4-Block Address

	db      $cf                                                     ; R6 - Load
	db      $87                                                     ; R6 - enable DMA;
COPYDMA_End:


DMACCode_SourceValue: dw 0



AltOutlinePoly
	ld a,(_colour)
	ld (DMACCode_SourceValue),a
	ex af,af'

	ld a,1
	ld (DMACLength),a

	ld de, (min_max_y)
	inc e

; get addr of ymin coords
 	ld h, HI(Vector_Table_X1)
	ld l,d				; d is 8 bit so can cheat

if LAYER_2_320 == 0
	ld a,192-1
	cp d
	ret c
endif

	// quick force to set the initial page
	ld a ,~63
	and d		; a = 0,64,128,192

	ld c,a
	set_screen_page_a_ex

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

	push hl

	ld l,a

	ld a,$3f
	and d
	ld h,a

	ex af,af'
	ld (hl),a

	ld l,c
	ld (hl),a
	ex af,af'

	pop hl

if LAYER_2_320 == 0
	ld a,192-1	;; if 256 high then quit after 192 lines - off end of screen
	cp d
	ret z
endif

	inc d		;; move onto next scan line

	ld a, e		;; compare against max y
	cp d		; if no carry then we have lines left to draw
	jr z,.exit


	inc hl		;; next psna in the table - current 8 bit so could use inc l

	
	ld a,63
	and d
	jr nz,.next_line

	inc_screen_page_ex
	jr  .next_line;
.exit:
	cp 255
	ret nz
	ret

CPU_FILL_SET_COLOUR:
	push de
;	ld a,15
	ld (CPU_FILL_COLOUR),a

	ld d,8*8
CPU_FILL_COLOUR: equ *+1
	ld e,0
	mul
	add de,FILL_8BIT_TEXTURES
	ld (CPU_FILL_SOURCE),de
	pop de
	ret

CPU_FILL_PATTERN:
	push af
	push bc
	push de
	push hl

CPU_FILL_DESTINATION: equ *+1
	ld de ,0 ;//pre calculated screen address

CPU_FILL_SOURCE: equ *+1
	ld hl ,0 ;//pre calculated screen address

	ld a, 7
	and d
	swapnib
	sra a

	add hl,a
	
	ld a,7
	and e
	add hl,a

	ld a,255
CPU_FILL_LENGTH: equ *+1
	ld bc, 16;length
	db $ed,$b7
;	ldpirx ;do{t:=(HL&$FFF8+E&7)*; {if t!=A DE*:=t;} DE++; BC--}while(BC>0)

	pop hl
	pop de
	pop bc
	pop af
	ret

	; Some sample textures

	align 8
if 1
FILL_8BIT_TEXTURES:	
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR    ;0
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR 
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 1*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,1*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR    ;1
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 1*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,1*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR 
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR    ;2
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,2*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 3*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR    ;3
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 3*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR,3*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                                                                                                                              
                        DB 4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR    ;4
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR,4*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR    ;5
                        DB 0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,5*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR    ;6
                        DB 0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR
                        DB 6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,6*FILL_COLOUR
                                                                                                                              
                        DB 7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR    ;7
                        DB 0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR
                        DB 7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR,0*FILL_COLOUR,7*FILL_COLOUR
                                                                                                                              
                        DB 8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR    ;8
                        DB 0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR
                        DB 8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR
                        DB 8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR   
                        DB 0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR
                        DB 8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR,0*FILL_COLOUR,8*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR    ;9
                        DB 9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR
                        DB 0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR   
                        DB 9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR   
                        DB 9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR
                        DB 9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,9*FILL_COLOUR
                        DB 9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR,9*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR    ;10
                        DB 10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR
                        DB 0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR   
                        DB 10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR
                        DB 0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR   
                        DB 10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR
                        DB 10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR
                        DB 10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,10*FILL_COLOUR,0*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR    ;11
                        DB 11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR
                        DB 0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR   
                        DB 11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR
                        DB 0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR   
                        DB 11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR
                        DB 11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,0*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR
                        DB 11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR,11*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR    ;12
                        DB 12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR
                        DB 0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR   
                        DB 12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR
                        DB 0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR   
                        DB 12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR
                        DB 0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR,0*FILL_COLOUR,12*FILL_COLOUR   
                        DB 12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR,12*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR    ;13
                        DB 13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR
                        DB 0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR
                        DB 13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR
                        DB 0*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR
                        DB 13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR
                        DB 0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR,0*FILL_COLOUR,13*FILL_COLOUR
                        DB 13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR,13*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR    ;14
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR
                        DB 0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,0*FILL_COLOUR,14*FILL_COLOUR
                        DB 14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR,14*FILL_COLOUR
                                                                                                                              
                        DB 0*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,0*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR    ;15,
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                        DB 0*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,0*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR 
                        DB 15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR,15*FILL_COLOUR
                                                                                                                              
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR    ;16
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR 
                        DB 16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR,16*FILL_COLOUR

else
_repeat macro
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
						db \0,\0,\0,\0,\0,\0,\0,\0
endm
FILL_8BIT_TEXTURES:	
	_repeat 0
	_repeat 1
	_repeat 2
	_repeat 3
	_repeat 4
	_repeat 5
	_repeat 6
	_repeat 7
	_repeat 8
	_repeat 9
	_repeat 10
	_repeat 11
	_repeat 12
	_repeat 13
	_repeat 14
	_repeat 15
	_repeat 16
endif
