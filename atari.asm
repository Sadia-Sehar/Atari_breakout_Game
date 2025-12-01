;  ATARI BREAKOUT - ENHANCED WITH BONUS FEATURES (FIXED)
org 100h

section .text

start:
    mov ax, 0003h       
    int 10h

    call hide_cursor
    call load_high_score

show_welcome:
    call clear_screen
    
    ; Draw title with color
    mov dh, 5
    mov dl, 20
    call set_cursor
    mov si, msg_welcome
    call print_string_colored
    
    ; Draw separator line
    mov dh, 6
    mov dl, 18
    call set_cursor
    mov al, 196
    mov ah, 09h
    mov bh, 0
    mov cx, 44
    mov bl, 0Bh
    int 10h

    ; Display High Score
    mov dh, 8
    mov dl, 28
    call set_cursor
    mov si, msg_highscore_label
    call print_string_colored_cyan
    
    mov dh, 8
    mov dl, 42
    call set_cursor
    mov ax, [high_score]
    call print_num

    ; Controls
    mov si, msg_rules1
    mov dh, 11
    mov dl, 20
    call print_string_at

    ; Brick values
    mov si, msg_rules2
    mov dh, 12
    mov dl, 20
    call print_string_at
    
    ; Powerups
    mov si, msg_rules3
    mov dh, 13
    mov dl, 20
    call print_string_at

    ; Objective
    mov si, msg_rules4
    mov dh, 14
    mov dl, 20
    call print_string_at
    
    ; Draw bottom separator
    mov dh, 16
    mov dl, 18
    call set_cursor
    mov al, 196
    mov ah, 09h
    mov bh, 0
    mov cx, 44
    mov bl, 0Bh
    int 10h
    
    ; Message with color
    mov dh, 18
    mov dl, 22
    call set_cursor
    mov si, msg_start
    call print_string_colored_green

wait_start:
    mov ah, 00h
    int 16h             
    cmp al, 0Dh         ; Enter key?
    je start_game_jmp   
    cmp al, 1Bh         ; Esc key?
    je exit_launcher
    jmp wait_start

start_game_jmp:
    jmp init_game
exit_launcher:
    jmp exit_program

;  GAME INITIALIZATION
init_game:
    call clear_screen
    
    mov word [score], 0
    mov byte [lives], 3
    mov byte [level], 1
    mov byte [ball_x], 40
    mov byte [ball_y], 20
    mov byte [vel_x], 1
    mov byte [vel_y], -1
    mov byte [paddle_x], 35
    mov byte [timer_tick], 0
    mov byte [ball_speed], 8        
    mov byte [paddle_width], 8       
    mov byte [double_points], 0      
    mov word [powerup_timer], 0      
    mov byte [powerup_active], 0

    call draw_frame                  
    call draw_interface
    call draw_bricks


;  MAIN GAME LOOP
game_loop:
   
    call update_score_lives
    cmp byte [powerup_active], 1
    jne skip_powerup_timer
    dec word [powerup_timer]
    cmp word [powerup_timer], 0
    jne skip_powerup_timer
    call deactivate_powerup

skip_powerup_timer:
    ; 3. SHORT DELAY
    mov cx, 0
    mov dx, 02500h
    mov ah, 86h
    int 15h

    ; 4. Check Keyboard Input
    mov ah, 01h
    int 16h
    jz check_ball_timer
    
    mov ah, 00h
    int 16h
    
    cmp al, 1Bh         ; Esc to exit
    je show_welcome

    cmp ah, 4Bh         
    je input_left
    cmp ah, 4Dh         
    je input_right
    jmp check_ball_timer

input_left:
    cmp byte [paddle_x], 1
    jle check_ball_timer
    call clear_paddle
    dec byte [paddle_x]
    dec byte [paddle_x]
    jmp redraw_paddle_gfx

input_right:
    mov al, [paddle_x]
    add al, [paddle_width]
    cmp al, 79
    jge check_ball_timer
    call clear_paddle
    inc byte [paddle_x]
    inc byte [paddle_x]

redraw_paddle_gfx:
    call draw_paddle

check_ball_timer:
    inc byte [timer_tick]
    mov al, [ball_speed]
    cmp byte [timer_tick], al
    jl game_loop
    
    mov byte [timer_tick], 0
    jmp physics_update

physics_update:
    call move_ball
   
    cmp byte [lives], 0
    je trigger_game_over
    
    call check_level_complete
    
    jmp game_loop

trigger_game_over:
    jmp game_over

;  CHECK LEVEL COMPLETE
check_level_complete:
    ; Count remaining bricks
    push ax
    push bx
    push cx
    push dx
    
    xor cx, cx          
    mov dh, 3           
.check_row:
    cmp dh, 7           
    jge .check_done
    
    mov dl, 5           
.check_col:
    cmp dl, 75          
    jge .next_row
    
    call set_cursor
    mov ah, 08h
    mov bh, 0
    int 10h
    
    cmp al, 219         
    jne .next_col
    inc cx              
    
.next_col:
    inc dl
    jmp .check_col
    
.next_row:
    inc dh
    jmp .check_row
    
.check_done:
    cmp cx, 0           
    jne .not_complete
    
    call next_level
    
.not_complete:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

;  NEXT LEVEL
next_level:
   
    pop dx
    pop cx
    pop bx
    pop ax
    
    inc byte [level]
    cmp byte [level], 6
    je trigger_win_game
    
    ;level complete message
    call clear_screen
    mov si, msg_level_complete
    mov dh, 10
    mov dl, 27
    call print_string_at
    
    mov si, msg_next_level
    mov dh, 12
    mov dl, 25
    call print_string_at
    
    mov dh, 12
    mov dl, 38
    call set_cursor
    mov al, [level]
    add al, '0'
    mov ah, 0Eh
    int 10h
    
    mov cx, 50
    mov dx, 0
    mov ah, 86h
    int 15h
    
    ; Increase difficulty
    cmp byte [ball_speed], 3
    jle skip_speed_up
    dec byte [ball_speed]   
skip_speed_up:
    
    mov byte [ball_x], 40
    mov byte [ball_y], 20
    mov byte [vel_x], 1
    mov byte [vel_y], -1
    
    call clear_screen
    call draw_frame
    call draw_interface
    call draw_bricks
    jmp game_loop

trigger_win_game:
    jmp win_game

;  GAME OVER / WIN LOGIC
game_over:
    call clear_screen
    mov si, msg_gameover
    mov dh, 10
    mov dl, 28
    call print_string_at
    
    mov si, msg_final_score
    mov dh, 12
    mov dl, 30
    call print_string_at
    
    mov dh, 12
    mov dl, 43
    call set_cursor
    mov ax, [score]
    call print_num
    
    call check_high_score
    jmp end_wait

win_game:
    call clear_screen
    mov si, msg_win
    mov dh, 10
    mov dl, 25
    call print_string_at
    
    mov si, msg_final_score
    mov dh, 12
    mov dl, 30
    call print_string_at
    
    mov dh, 12
    mov dl, 43
    call set_cursor
    mov ax, [score]
    call print_num
    
    call check_high_score

end_wait:
    mov ah, 00h
    int 16h
    jmp start

exit_program:
    mov ax, 0003h
    int 10h
    mov ax, 4C00h
    int 21h

;  MOVE BALL & PHYSICS (FIXED VERSION)
move_ball:
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    mov al, ' '
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 07h
    int 10h

    ;New Position
    mov al, [ball_x]
    add al, [vel_x]
    mov [ball_x], al

    mov al, [ball_y]
    add al, [vel_y]
    mov [ball_y], al

    ; Collision Detection - LEFT WALL
    cmp byte [ball_x], 1
    jg .check_right
    neg byte [vel_x]
    mov byte [ball_x], 2        
    jmp .check_ceil
    
.check_right:
    cmp byte [ball_x], 78
    jl .check_ceil
    neg byte [vel_x]
    mov byte [ball_x], 77       

.check_ceil:
    ; TOP WALL
    cmp byte [ball_y], 2
    jg .check_floor
    neg byte [vel_y]
    mov byte [ball_y], 3        
    jmp .check_obj

.check_floor:
    cmp byte [ball_y], 24
    jl .check_obj
    jmp lose_life_handler

.check_obj:
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    
    mov ah, 08h
    mov bh, 0
    int 10h
    
    cmp al, ' '
    je draw_new_ball_loc
    
    cmp al, 219         ; Block?
    jne .check_powerup
    
    cmp byte [ball_y], 23   ; Paddle row?
    je hit_paddle_handler
    
    jmp hit_brick_handler

.check_powerup:
    cmp al, 'P'         ; Powerup char?
    je hit_powerup_handler
    jmp draw_new_ball_loc

hit_paddle_handler:
    call beep_paddle
    neg byte [vel_y]
    mov byte [ball_y], 22       
    jmp draw_new_ball_loc

hit_brick_handler:
    call beep_brick
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    mov ah, 08h
    mov bh, 0
    int 10h             
    mov bl, ah
    and bl, 0Fh         
    push bx             
   
    mov dh, [ball_y]
    mov dl, [ball_x]
    
    ; Find start of brick 
    sub dl, 5           
    xor ah, ah
    mov al, dl
    mov dl, 5
    div dl              
    mov dl, 5
    mul dl              
    add al, 5           
    mov dl, al          
    
    call set_cursor
    mov ax, 0920h       
    mov bx, 0007h
    mov cx, 4           
    int 10h
    
    pop bx              ; Restore color
    
    ; Calculate score based on color
    xor ax, ax
    cmp bl, 0Ch         
    jne .check_yellow
    mov ax, 7           
    jmp .add_score
    
.check_yellow:
    cmp bl, 0Eh         
    jne .check_green
    mov ax, 5           
    jmp .add_score
    
.check_green:
    cmp bl, 0Ah         
    jne .check_blue
    mov ax, 3           
    jmp .add_score
    
.check_blue:
    mov ax, 1           
    
.add_score:
    cmp byte [double_points], 1
    jne .no_double
    shl ax, 1           
.no_double:
    add [score], ax
    call maybe_spawn_powerup
    
    neg byte [vel_y]
    jmp draw_new_ball_loc

hit_powerup_handler:
    call beep_powerup
    
    ; Erase powerup
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    mov ax, 0920h
    mov bx, 0007h
    mov cx, 1
    int 10h
    
    ; Activate random powerup
    call activate_powerup
    jmp draw_new_ball_loc

lose_life_handler:
    call beep_die
    dec byte [lives]
    
    ; Deactivate any powerups
    call deactivate_powerup
    
    mov byte [ball_x], 40
    mov byte [ball_y], 15
    mov byte [vel_y], -1
    
    mov cx, 20
    mov dx, 0
    mov ah, 86h
    int 15h
    jmp draw_new_ball_loc

draw_new_ball_loc:
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    mov al, 'O'
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Eh
    int 10h
    ret
	
;  POWERUP SYSTEM
maybe_spawn_powerup:
    push ax
    push bx
    push cx
    push dx
    
    mov ah, 00h
    int 1Ah             
    and dl, 0Fh         
    cmp dl, 1           
    jne .no_spawn
    
    mov dh, [ball_y]
    mov dl, [ball_x]
    call set_cursor
    mov al, 'P'
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Dh         ; Magenta
    int 10h
    
.no_spawn:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

activate_powerup:
    push ax
    push dx
    
    mov ah, 00h
    int 1Ah
    and dl, 03h         ; 0-3
    
    cmp dl, 0
    je .big_paddle
    cmp dl, 1
    je .double_points
    jmp .slow_ball
    
.big_paddle:
    mov byte [paddle_width], 12
    mov si, msg_powerup_big
    jmp .show_msg
    
.double_points:
    mov byte [double_points], 1
    mov si, msg_powerup_double
    jmp .show_msg
    
.slow_ball:
    add byte [ball_speed], 3
    mov si, msg_powerup_slow
    
.show_msg:
    mov byte [powerup_active], 1
    mov word [powerup_timer], 300  ; ~15 seconds
    
    push si
    mov dh, 22
    mov dl, 25
    call print_string_at
    pop si
    
    pop dx
    pop ax
    ret

deactivate_powerup:
    push ax
    push bx
    push cx
    push dx
    
    ; Reset paddle size
    call clear_paddle
    mov byte [paddle_width], 8
    call draw_paddle
    
    ; Reset ball speed
    mov al, [level]
    mov bl, 8
    sub bl, al
    cmp bl, 3
    jge .speed_ok
    mov bl, 3
.speed_ok:
    mov [ball_speed], bl
    
    ; Reset double points
    mov byte [double_points], 0
    mov byte [powerup_active], 0
    
    ; Clear powerup message
    mov dh, 22
    mov dl, 0
    call set_cursor
    mov cx, 80
    mov al, ' '
    mov ah, 09h
    mov bh, 0
    mov bl, 07h
    int 10h
    
    pop dx
    pop cx
    pop bx
    pop ax
    ret

;  DRAWING SUBROUTINES
draw_frame:
    push ax
    push bx
    push cx
    push dx
    
    ; Top border 
    mov dh, 1
    mov dl, 0
    call set_cursor
    mov al, 196         
    mov ah, 09h
    mov bh, 0
    mov cx, 80
    mov bl, 0Fh         
    int 10h
    
    ; Bottom border 
    mov dh, 24
    mov dl, 0
    call set_cursor
    mov al, 196
    mov ah, 09h
    mov bh, 0
    mov cx, 80
    mov bl, 0Fh
    int 10h
    
.frame_done:
    ; Corners
    mov dh, 1
    mov dl, 0
    call set_cursor
    mov al, 218         ; Top-left corner
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Fh
    int 10h
    
    mov dl, 79
    call set_cursor
    mov al, 191         ; Top-right corner
    mov ah, 09h
    int 10h
    
    mov dh, 24
    mov dl, 0
    call set_cursor
    mov al, 192         ; Bottom-left corner
    mov ah, 09h
    int 10h
    
    mov dl, 79
    call set_cursor
    mov al, 217         ; Bottom-right corner
    mov ah, 09h
    int 10h
    
    pop dx
    pop cx
    pop bx
    pop ax
    ret

draw_paddle:
    mov dh, 23
    mov dl, [paddle_x]
    call set_cursor
    
    mov al, 219
    mov ah, 09h
    mov bh, 0
    xor ch, ch
    mov cl, [paddle_width]
    mov bl, 09h
    int 10h
    ret

clear_paddle:
    mov dh, 23
    mov dl, [paddle_x]
    call set_cursor
    
    mov al, ' '
    mov ah, 09h
    mov bh, 0
    mov cx, 12          
    mov bl, 07h
    int 10h
    ret

draw_bricks:
    ; Row 1 (Red - 7 pts)
    mov dh, 3
    mov dl, 5
    mov cx, 14          
    mov bl, 0Ch
    call draw_brick_row
    
    ; Row 2 (Yellow - 5 pts)
    mov dh, 4
    mov dl, 5
    mov cx, 14
    mov bl, 0Eh
    call draw_brick_row

    ; Row 3 (Green - 3 pts)
    mov dh, 5
    mov dl, 5
    mov cx, 14
    mov bl, 0Ah
    call draw_brick_row

    ; Row 4 (Blue - 1 pt)
    mov dh, 6
    mov dl, 5
    mov cx, 14
    mov bl, 09h
    call draw_brick_row

    ret

draw_brick_row:
    push cx
    push dx
.brick_loop:
    push cx
    call set_cursor
    mov al, 219
    mov ah, 09h
    mov bh, 0
    mov cx, 4           
    int 10h
    add dl, 5           
    pop cx
    loop .brick_loop
    pop dx
    pop cx
    ret

draw_interface:
    mov dh, 0
    mov dl, 0
    call set_cursor
    mov si, msg_score
    call print_string
    
    mov dh, 0
    mov dl, 35
    call set_cursor
    mov si, msg_level_label
    call print_string
    ret

update_score_lives:
    ; Score
    mov dh, 0
    mov dl, 7
    call set_cursor
    mov ax, [score]
    call print_num

    ; Level
    mov dh, 0
    mov dl, 42
    call set_cursor
    mov al, [level]
    add al, '0'
    mov ah, 0Eh
    int 10h

    ; Lives
    mov dh, 0
    mov dl, 70
    call set_cursor
    mov si, msg_lives
    call print_string
    
    mov dh, 0
    mov dl, 77
    call set_cursor
    mov al, [lives]
    add al, '0'
    mov ah, 0Eh
    int 10h
    ret

;  HIGH SCORE SYSTEM (FILE I/O)
load_high_score:
    push ax
    push bx
    push cx
    push dx
    
    mov ah, 3Dh         
    mov al, 0           
    mov dx, highscore_file
    int 21h
    jc .no_file         
    
    mov bx, ax          ; File handle
    
    ; Read high score
    mov ah, 3Fh         
    mov cx, 2           
    mov dx, high_score
    int 21h
    
    ; Close file
    mov ah, 3Eh
    int 21h
    jmp .done
    
.no_file:
    mov word [high_score], 0
    
.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

check_high_score:
    push ax
    push bx
    push cx
    push dx
    
    ; Check if new high score
    mov ax, [score]
    cmp ax, [high_score]
    jle .not_high
    
    ; New high score!
    mov [high_score], ax
    
    ; Show message
    mov dh, 14
    mov dl, 25
    call set_cursor
    mov si, msg_new_highscore
    call print_string
    
    call save_high_score
    
.not_high:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

save_high_score:
    push ax
    push bx
    push cx
    push dx
    
    ; Create/Open file
    mov ah, 3Ch         
    mov cx, 0           
    mov dx, highscore_file
    int 21h
    jc .error
    
    mov bx, ax         
    
    ; Write high score
    mov ah, 40h         
    mov cx, 2           
    mov dx, high_score
    int 21h
    mov ah, 3Eh
    int 21h
    
.error:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
	
;  UTILITIES
set_cursor:
    mov ah, 02h
    mov bh, 0
    int 10h
    ret

clear_screen:
    mov ax, 0003h
    int 10h
    call hide_cursor
    ret

hide_cursor:
    mov ah, 01h
    mov ch, 20h
    int 10h
    ret

print_string_at:
    call set_cursor
print_string:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0Eh
    int 10h
    jmp print_string
.done:
    ret

print_string_colored:
    push ax
    push bx
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Eh         
    int 10h
    inc dl
    mov ah, 02h
    int 10h
    jmp .loop
.done:
    pop bx
    pop ax
    ret

print_string_colored_cyan:
    push ax
    push bx
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Bh        
    int 10h
    inc dl
    mov ah, 02h
    int 10h
    jmp .loop
.done:
    pop bx
    pop ax
    ret

print_string_colored_green:
    push ax
    push bx
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    mov bl, 0Ah         
    int 10h
    inc dl
    mov ah, 02h
    int 10h
    jmp .loop
.done:
    pop bx
    pop ax
    ret

print_num:
    push bx
    push cx
    push dx
    
    xor cx, cx
    mov bx, 10
    
    cmp ax, 0
    jne .convert_loop
    push ax
    inc cx
    jmp .print_loop
    
.convert_loop:
    cmp ax, 0
    je .print_loop
    xor dx, dx
    div bx
    add dl, '0'
    push dx
    inc cx
    jmp .convert_loop
    
.print_loop:
    cmp cx, 0
    je .done
    pop dx
    mov al, dl
    mov ah, 0Eh
    int 10h
    dec cx
    jmp .print_loop
    
.done:
    pop dx
    pop cx
    pop bx
    ret

;  AUDIO
beep_paddle:
    mov bx, 1000
    jmp do_beep
beep_brick:
    mov bx, 1500
    jmp do_beep
beep_die:
    mov bx, 400
    jmp do_beep
beep_powerup:
    mov bx, 2000
do_beep:
    mov al, 182
    out 43h, al
    mov ax, bx
    out 42h, al
    mov al, ah
    out 42h, al
    in al, 61h
    or al, 03h
    out 61h, al
    
    mov cx, 2
    mov dx, 0
    mov ah, 86h
    int 15h
    
    in al, 61h
    and al, 0FCh
    out 61h, al
    ret

;  DATA SECTION
section .data

msg_welcome  db 'ATARI BREAKOUT EXTREME', 0
msg_highscore_label db 'High Score: ', 0
msg_rules1   db 'LEFT/RIGHT Arrows = Move Paddle', 0
msg_rules2   db 'Red=7pts Yellow=5pts Green=3pts Blue=1pt', 0
msg_rules3   db 'Collect P powerups for bonuses!', 0
msg_rules4   db 'Complete 5 Levels to Win!', 0
msg_start    db 'Press ENTER to Start', 0
msg_score    db 'Score: ', 0
msg_level_label db 'Level: ', 0
msg_lives    db 'Lives: ', 0
msg_gameover db 'GAME OVER - Press Key', 0
msg_win      db 'YOU WIN! ALL LEVELS COMPLETE!', 0
msg_final_score db 'Final Score: ', 0
msg_new_highscore db '*** NEW HIGH SCORE! ***', 0
msg_level_complete db 'LEVEL COMPLETE!', 0
msg_next_level db 'Next Level: ', 0
msg_powerup_big db 'BIGGER PADDLE!', 0
msg_powerup_double db 'DOUBLE POINTS!', 0
msg_powerup_slow db 'SLOW BALL!', 0

highscore_file db 'BREAKOUT.HI', 0

ball_x      db 40
ball_y      db 20
vel_x       db 1
vel_y       db -1
paddle_x    db 35
paddle_width db 8
score       dw 0
high_score  dw 0
lives       db 3
level       db 1
timer_tick  db 0
ball_speed  db 8
double_points db 0
powerup_active db 0
powerup_timer dw 0