
CPU_WRITE_PIXEL: macro
	ld (de),a
	inc e
	endm

CPU_WRITE_PIXEL_32: macro
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	CPU_WRITE_PIXEL
	endm

Fill_DMA	macro
if FILL_PATTERN == 1
	call CPU_FILL_PATTERN 
else

if DMA_QUICK == 1
    call DMA_QuickFill
else
	call DMAFILL
endif
endif
	endm


ex_page: db 0

set_screen_page_ex: macro \0
	ld a,\0+%10000
	ld (ex_page),a
	push bc

    ld bc, $123b   
	out (c), a

	pop bc
	endm


set_screen_page_a_ex: macro \0
	rlc a
	rlc a

	or %10000
	ld (ex_page),a
	push bc

    ld bc, $123b   
	out (c), a

	pop bc
	endm


set_screen_page_ex_have_bc_hl macro \0
	ld a,\0+%10000
	ld (hl),a
	out (c), a
	endm

	
set_screen_page_ex_have_bc macro \0
	ld a,%10000+\0
	ld (ex_page),a
	out (c), a
	endm


inc_screen_page_ex:  macro
	ld a,(ex_page)
	inc a
	ld (ex_page),a
	push bc
   	ld bc, $123b   
	out (c), a
	pop bc
	endm


;   ld bc, $123b   
;	ld hl,ex_page
inc_screen_page_ex_have_bc_hl: macro
	inc (hl)
	ld a,(hl)
	out (c), a
	endm

inc_screen_page_ex_have_bc: macro
	ld a,(ex_page)
	inc a
	ld (ex_page),a
	out (c), a
	endm

set_background_screen_macro macro
	ld a,(shadow_layer_2_page)
	add a,\0
	add a,a
	nextreg MMU_SLOT2,a
	inc a
	nextreg MMU_SLOT3,a
	endm

Fill_Ends	macro
	ld a,b
	cp 72 & 63
	jr nz,.exit 
.exit:
	ld a,(_colour)
	ld (bc) , a
	ld c,iyl
	ld (bc) , a
	endm

Fill_Lines	macro
	push bc
	push de
	push hl


	ld a,(_colour)
	ld h,b
	ld d,h
	ld l,e

	ld (hl),a

	ld a, iyl	; length

	sub e
	ld b, 0
	ld c, a

	inc bc
	ld e,l
	inc l

	ldir
	pop hl
	pop de
	pop bc

	endm


flip_screens:
if TRIPPLE_BUFFER == 1
	push ix
	ld ix,first_layer_2_page
	ld h,(ix+0)
	ld l,(ix+1)
	ld a,(ix+2)


	ld (ix+0),l
	ld (ix+1),a
	ld (ix+2),h
	
	pop ix
else
	ld hl, (first_layer_2_page)
	ld a ,h
	ld h,l
	ld l ,a
	ld	(first_layer_2_page),hl
endif
	call set_front_back_buffers
	ret


set_screen_page_noB4:
	push af
	push bc
    or %1011      ; shadow layer2 , is visible and layer 2 write paging

    ld bc, $123b   
	out (c), a
	pop bc
	pop af
    ret





save_background:
	ld d,MMU_SLOT2
	call get_CR
	ld (page2),a

	ld d,MMU_SLOT3
	call get_CR
	ld (page3),a

	ret

reset_background
	ld a,(page2)
	nextreg MMU_SLOT2,a
	ld a,(page3)
	nextreg MMU_SLOT3,a
	ret;


page2: db 0
page3: db 0
layer_2_flipped: db %00001000

if LAYER_2_320 == 1

first_layer_2_page: db 9
shadow_layer_2_page: db 9+(320/64)*(FB_DIFFERENT)
if TRIPPLE_BUFFER == 1
third_layer_2_page: db 9+(320/64)*2*(FB_DIFFERENT)
endif
else

first_layer_2_page: db 9
shadow_layer_2_page: db 9+(192/64)*(FB_DIFFERENT)
if TRIPPLE_BUFFER == 1
third_layer_2_page: db 9+(320/64)*2*(FB_DIFFERENT)
endif

endif


video_setup:
	call save_background

	ld d,$69
	call get_CR
	or $80
	ld (cr_69),a

	nextreg $69,a

	call set_front_back_buffers

	; spriets clip window to 320x256
	nextreg $1c ,%00000010
	nextreg $19,0
	nextreg $19,320/2-1
	nextreg $19,0
	nextreg $19,256-1

if LAYER_2_320 == 1
	; layer 2 control 320x256
	nextreg $70, %00010000

	; layer 2 clip window to 320x256
	nextreg $1c ,%00000001
	nextreg $18,0
	nextreg $18,320/2-1
	nextreg $18,0
	nextreg $18,256-1

else
	; layer 2 control 256x192
	nextreg $70, %00000000

	; layer 2 clip window to 256 x 192
	nextreg $1c ,%00000001
	nextreg $18,0
	nextreg $18,-1+256
	nextreg $18,0
	nextreg $18,-1+192
endif

if DDMA == 0
	ld a, %00000000     ; bank 0
	call set_screen_page_nob4

	set_screen_page_ex 0
endif
    nextreg $15,%00000011 ; no low rez , LSU , sprites over border , sprite visible

    ret

set_front_back_buffers:
    ld a,(first_layer_2_page)
    nextreg $12 , a ; what was hidden is now visible
	ld a,(shadow_layer_2_page)
    nextreg $13 , a ; so this will now be hidden
	ret



