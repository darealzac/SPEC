bits 64
default rel

global efi_main

section .text code align=16

efi_main:
    push rbp
    mov rbp, rsp
    sub rsp, 32

    mov [rel image_handle], rcx
    mov [rel system_table], rdx
    mov rax, [rdx + 48]
    mov [rel console_in], rax
    mov rax, [rax + 16]
    mov [rel key_event], rax
    mov rax, [rdx + 64]
    mov [rel console_out], rax
    mov rax, [rdx + 96]
    mov [rel boot_services], rax

    call init_filesystem
    test rax, rax
    jz .filesystem_ready
    lea rcx, [rel filesystem_warning]
    call print_ascii
.filesystem_ready:

    mov rcx, [rel console_out]
    mov rax, [rcx + 48]
    call rax

    mov rcx, [rel console_out]
    mov edx, 0x07
    mov rax, [rcx + 40]
    call rax

    lea rcx, [rel banner]
    call print_ascii
    lea rcx, [rel nex_notice]
    call print_ascii

.prompt:
    mov dword [rel line_length], 0
    lea rcx, [rel prompt_prefix]
    call print_ascii
    lea rcx, [rel working_dir]
    call print_ascii
    lea rcx, [rel prompt_suffix]
    call print_ascii

.read_key:
    call read_key
    cmp eax, 13
    je .submit
    cmp eax, 8
    je .backspace
    cmp eax, 32
    jb .read_key
    cmp eax, 126
    ja .read_key
    cmp dword [rel line_length], 127
    jae .read_key

    mov ecx, [rel line_length]
    lea rdx, [rel line_buffer]
    mov [rdx + rcx], al
    inc ecx
    mov [rel line_length], ecx
    mov byte [rdx + rcx], 0
    mov [rel echo_char], ax
    mov word [rel echo_char + 2], 0
    lea rcx, [rel echo_char]
    call print_z
    jmp .read_key

.backspace:
    cmp dword [rel line_length], 0
    je .read_key
    dec dword [rel line_length]
    mov ecx, [rel line_length]
    lea rdx, [rel line_buffer]
    mov byte [rdx + rcx], 0
    lea rcx, [rel erase_char]
    call print_z
    jmp .read_key

.submit:
    mov ecx, [rel line_length]
    lea rdx, [rel line_buffer]
    mov byte [rdx + rcx], 0
    lea rcx, [rel newline]
    call print_z

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_help]
    call token_eq_ci
    test eax, eax
    jnz .help

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_ver]
    call token_eq_ci
    test eax, eax
    jnz .version

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_cls]
    call token_eq_ci
    test eax, eax
    jnz .clear

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_clear]
    call token_eq_ci
    test eax, eax
    jnz .clear

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_cd]
    call token_eq_ci
    test eax, eax
    jnz .cd

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_ls]
    call token_eq_ci
    test eax, eax
    jnz .ls

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_lsblk]
    call token_eq_ci
    test eax, eax
    jnz .lsblk

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_mkdir]
    call token_eq_ci
    test eax, eax
    jnz .mkdir

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_nn]
    call token_eq_ci
    test eax, eax
    jnz .nn

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_echo]
    call token_eq_ci
    test eax, eax
    jnz .echo

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_nex]
    call token_eq_ci
    test eax, eax
    jnz .nex

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_reboot]
    call token_eq_ci
    test eax, eax
    jnz .reboot

    lea rcx, [rel line_buffer]
    lea rdx, [rel cmd_exit]
    call token_eq_ci
    test eax, eax
    jnz .exit

    cmp byte [rel line_buffer], 0
    je .prompt
    lea rcx, [rel unknown_command]
    call print_ascii
    jmp .prompt

.help:
    lea rcx, [rel help_text]
    call print_ascii
    jmp .prompt

.version:
    lea rcx, [rel version_text]
    call print_ascii
    jmp .prompt

.clear:
    mov rcx, [rel console_out]
    mov rax, [rcx + 48]
    call rax
    jmp .prompt

.cd:
    cmp byte [rel filesystem_ready], 0
    je .filesystem_unavailable
    call get_argument
    test byte [rax], 0xff
    jz .show_directory
    mov rcx, rax
    call resolve_path
    test eax, eax
    jnz .path_too_long
    mov qword [rel file_mode], 1
    mov qword [rel file_attributes], 0
    call open_path
    test rax, rax
    jnz .path_not_found
    call get_file_info
    test rax, rax
    jnz .not_a_directory
    test qword [rel file_info_buffer + 72], 0x10
    jz .not_a_directory
    lea rcx, [rel path_buffer]
    lea rdx, [rel working_dir]
    call copy_string
    call close_opened_file
    jmp .prompt
.show_directory:
    lea rcx, [rel working_dir]
    call print_ascii
    lea rcx, [rel newline]
    call print_z
    jmp .prompt
.not_a_directory:
    call close_opened_file
    lea rcx, [rel not_a_directory]
    call print_ascii
    jmp .prompt
.path_not_found:
    lea rcx, [rel path_not_found]
    call print_ascii
    jmp .prompt
.path_too_long:
    lea rcx, [rel path_too_long]
    call print_ascii
    jmp .prompt
.filesystem_unavailable:
    lea rcx, [rel filesystem_warning]
    call print_ascii
    jmp .prompt

.ls:
    cmp byte [rel filesystem_ready], 0
    je .filesystem_unavailable
    call get_argument
    mov rcx, rax
    call resolve_path
    test eax, eax
    jnz .path_too_long
    call list_directory
    jmp .prompt

.lsblk:
    call list_boot_block_device
    jmp .prompt

.mkdir:
    cmp byte [rel filesystem_ready], 0
    je .filesystem_unavailable
    call get_argument
    cmp byte [rax], 0
    je .mkdir_failed
    mov rcx, rax
    call resolve_path
    test eax, eax
    jnz .path_too_long
    mov rax, 0x8000000000000003
    mov [rel file_mode], rax
    mov qword [rel file_attributes], 0x10
    call open_path
    test rax, rax
    jnz .mkdir_failed
    call get_file_info
    test rax, rax
    jnz .mkdir_failed_close
    test qword [rel file_info_buffer + 72], 0x10
    jz .mkdir_failed_close
    call close_opened_file
    lea rcx, [rel directory_ready]
    call print_ascii
    jmp .prompt
.mkdir_failed_close:
    call close_opened_file
.mkdir_failed:
    lea rcx, [rel directory_create_failed]
    call print_ascii
    jmp .prompt

.nn:
    cmp byte [rel filesystem_ready], 0
    je .filesystem_unavailable
    call get_argument
    cmp byte [rax], 0
    jne .nn_has_name
    lea rax, [rel default_filename]
.nn_has_name:
    mov rcx, rax
    call resolve_path
    test eax, eax
    jnz .path_too_long
    mov rax, 0x8000000000000003
    mov [rel file_mode], rax
    mov qword [rel file_attributes], 0x20
    call open_path
    test rax, rax
    jnz .path_not_found
    call get_file_info
    test rax, rax
    jnz .editor_open_failed
    test qword [rel file_info_buffer + 72], 0x10
    jnz .editor_is_directory
    mov rax, [rel file_info_buffer + 8]
    cmp rax, 4095
    ja .editor_file_too_large
    mov [rel file_io_size], rax
    test rax, rax
    jz .editor_file_loaded
    mov rcx, [rel opened_file]
    lea rdx, [rel file_io_size]
    lea r8, [rel editor_buffer]
    mov rax, [rcx + 32]
    call rax
    test rax, rax
    jnz .editor_open_failed
.editor_file_loaded:
    mov eax, [rel file_io_size]
    mov [rel editor_length], eax
    lea rdx, [rel editor_buffer]
    mov byte [rdx + rax], 0
    call run_editor
    call close_opened_file
    jmp .prompt
.editor_file_too_large:
    call close_opened_file
    lea rcx, [rel editor_file_too_large]
    call print_ascii
    jmp .prompt
.editor_open_failed:
    call close_opened_file
    lea rcx, [rel editor_open_failed]
    call print_ascii
    jmp .prompt
.editor_is_directory:
    call close_opened_file
    lea rcx, [rel editor_is_directory]
    call print_ascii
    jmp .prompt

.echo:
    lea r8, [rel line_buffer]
.echo_skip_command:
    mov al, [r8]
    test al, al
    jz .echo_empty
    cmp al, ' '
    je .echo_skip_spaces
    inc r8
    jmp .echo_skip_command
.echo_skip_spaces:
    cmp byte [r8], ' '
    jne .echo_copy
    inc r8
    jmp .echo_skip_spaces
.echo_copy:
    lea r9, [rel echo_buffer]
.echo_copy_loop:
    movzx eax, byte [r8]
    mov [r9], ax
    add r9, 2
    inc r8
    test al, al
    jnz .echo_copy_loop
    lea rcx, [rel echo_buffer]
    call print_z
    lea rcx, [rel newline]
    call print_z
    jmp .prompt
.echo_empty:
    lea rcx, [rel newline]
    call print_z
    jmp .prompt

.nex:
    lea rcx, [rel nex_notice]
    call print_ascii
    jmp .prompt

.reboot:
    mov rax, [rel system_table]
    mov rax, [rax + 88]
    mov rax, [rax + 104]
    xor ecx, ecx
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    call rax
    lea rcx, [rel reboot_failed]
    call print_ascii
    jmp .prompt

.exit:
    lea rcx, [rel exit_text]
    call print_ascii
    xor eax, eax
    add rsp, 32
    pop rbp
    ret

init_filesystem:
    push rbp
    mov rbp, rsp
    sub rsp, 32

    mov rcx, [rel image_handle]
    lea rdx, [rel loaded_image_guid]
    lea r8, [rel loaded_image]
    mov rax, [rel boot_services]
    mov rax, [rax + 152]
    call rax
    test rax, rax
    jnz .done

    mov rax, [rel loaded_image]
    mov rcx, [rax + 24]
    mov [rel device_handle], rcx
    lea rdx, [rel simple_fs_guid]
    lea r8, [rel fs_interface]
    mov rax, [rel boot_services]
    mov rax, [rax + 152]
    call rax
    test rax, rax
    jnz .done

    mov rcx, [rel fs_interface]
    lea rdx, [rel root_handle]
    mov rax, [rcx + 8]
    call rax
    test rax, rax
    jnz .done

    mov byte [rel filesystem_ready], 1
.done:
    add rsp, 32
    pop rbp
    ret

list_boot_block_device:
    push rbp
    mov rbp, rsp
    sub rsp, 32

    mov qword [rel block_io_interface], 0
    mov rcx, [rel device_handle]
    test rcx, rcx
    jz .unavailable
    lea rdx, [rel block_io_guid]
    lea r8, [rel block_io_interface]
    mov rax, [rel boot_services]
    mov rax, [rax + 152]
    call rax
    test rax, rax
    jnz .unavailable

    mov rax, [rel block_io_interface]
    mov rax, [rax + 8]
    mov [rel block_media], rax
    test rax, rax
    jz .unavailable

    lea rcx, [rel lsblk_header]
    call print_ascii
    lea rcx, [rel lsblk_boot_prefix]
    call print_ascii
    mov rax, [rel block_media]
    cmp byte [rax + 6], 0
    je .disk
    lea rcx, [rel lsblk_partition_type]
    call print_ascii
    jmp .print_size
.disk:
    lea rcx, [rel lsblk_disk_type]
    call print_ascii
.print_size:
    mov rax, [rel block_media]
    cmp byte [rax + 5], 0
    je .no_media
    mov rax, [rax + 24]
    inc rax
    mov rcx, [rel block_media]
    mov ecx, [rcx + 12]
    mul rcx
    test rdx, rdx
    jnz .size_overflow
    call print_hex64
    jmp .print_block_size
.size_overflow:
    lea rcx, [rel lsblk_size_overflow]
    call print_ascii
.print_block_size:
    lea rcx, [rel lsblk_block_size_prefix]
    call print_ascii
    mov rax, [rel block_media]
    mov eax, [rax + 12]
    call print_hex64
    lea rcx, [rel lsblk_removable_prefix]
    call print_ascii
    cmp byte [rel block_media + 4], 0
    je .not_removable
    lea rcx, [rel lsblk_yes]
    call print_ascii
    jmp .print_readonly
.not_removable:
    lea rcx, [rel lsblk_no]
    call print_ascii
.print_readonly:
    lea rcx, [rel lsblk_readonly_prefix]
    call print_ascii
    mov rax, [rel block_media]
    cmp byte [rax + 7], 0
    je .writable
    lea rcx, [rel lsblk_yes]
    call print_ascii
    jmp .row_end
.writable:
    lea rcx, [rel lsblk_no]
    call print_ascii
.row_end:
    lea rcx, [rel newline]
    call print_z
    jmp .done
.no_media:
    lea rcx, [rel lsblk_no_media]
    call print_ascii
    jmp .done
.unavailable:
    lea rcx, [rel lsblk_unavailable]
    call print_ascii
.done:
    add rsp, 32
    pop rbp
    ret

read_key:
    push rbp
    mov rbp, rsp
    sub rsp, 32
.wait_for_key:
    mov rcx, [rel console_in]
    lea rdx, [rel key_buffer]
    mov rax, [rcx + 8]
    call rax
    test rax, rax
    jz .key_ready

    mov rcx, 1
    lea rdx, [rel key_event]
    lea r8, [rel wait_index]
    mov rax, [rel boot_services]
    mov rax, [rax + 96]
    call rax
    jmp .wait_for_key
.key_ready:
    movzx eax, word [rel key_buffer + 2]
    add rsp, 32
    pop rbp
    ret

get_argument:
    lea rcx, [rel line_buffer]
.skip_command:
    mov al, [rcx]
    test al, al
    jz .skip_spaces
    cmp al, ' '
    je .skip_spaces
    inc rcx
    jmp .skip_command
.skip_spaces:
    cmp byte [rcx], ' '
    jne .done
    inc rcx
    jmp .skip_spaces
.done:
    mov rax, rcx
    ret

; Build an absolute ASCII path in path_buffer from an argument and working_dir.
resolve_path:
    push rsi
    push rdi
    sub rsp, 40
    mov r9, rcx
    lea rdi, [rel path_buffer]
    lea r8, [rel path_buffer + 127]

    cmp byte [r9], 0
    je .copy_working_dir
    cmp byte [r9], '.'
    jne .check_absolute
    cmp byte [r9 + 1], 0
    je .current_directory
    cmp byte [r9 + 1], '.'
    jne .check_absolute
    cmp byte [r9 + 2], 0
    je .parent_directory
.current_directory:
    lea r9, [rel empty_path]
    jmp .copy_working_dir

.check_absolute:
    cmp byte [r9], '/'
    je .absolute_path
    cmp byte [r9], 92
    je .absolute_path
    lea rsi, [rel working_dir]
.copy_working_dir:
    lea rsi, [rel working_dir]
.copy_cwd:
    mov al, [rsi]
    test al, al
    jz .cwd_copied
    cmp rdi, r8
    jae .too_long
    mov [rdi], al
    inc rsi
    inc rdi
    jmp .copy_cwd
.cwd_copied:
    cmp byte [r9], 0
    je .finish
    mov al, [rdi - 1]
    cmp al, 92
    je .copy_argument
    cmp rdi, r8
    jae .too_long
    mov byte [rdi], 92
    inc rdi
    jmp .copy_argument

.absolute_path:
    mov byte [rdi], 92
    inc rdi
.skip_leading_slashes:
    mov al, [r9]
    cmp al, '/'
    je .skip_one_slash
    cmp al, 92
    jne .copy_argument
.skip_one_slash:
    inc r9
    jmp .skip_leading_slashes

.copy_argument:
    mov rsi, r9
.copy_arg_loop:
    mov al, [rsi]
    test al, al
    jz .finish
    cmp rdi, r8
    jae .too_long
    cmp al, '/'
    jne .store_path_char
    mov al, 92
.store_path_char:
    mov [rdi], al
    inc rsi
    inc rdi
    jmp .copy_arg_loop

.parent_directory:
    lea rsi, [rel working_dir]
.copy_parent_base:
    mov al, [rsi]
    test al, al
    jz .trim_parent
    cmp rdi, r8
    jae .too_long
    mov [rdi], al
    inc rsi
    inc rdi
    jmp .copy_parent_base
.trim_parent:
    lea rax, [rel path_buffer + 1]
    cmp rdi, rax
    jbe .finish
    dec rdi
.find_parent_separator:
    lea rax, [rel path_buffer]
    cmp rdi, rax
    je .finish
    cmp byte [rdi - 1], 92
    je .parent_separator_found
    dec rdi
    jmp .find_parent_separator
.parent_separator_found:
    lea rax, [rel path_buffer + 1]
    cmp rdi, rax
    jbe .finish
    dec rdi
    mov byte [rdi], 0
    jmp .resolved

.finish:
    mov byte [rdi], 0
.resolved:
    xor eax, eax
    jmp .return
.too_long:
    mov eax, 1
.return:
    add rsp, 40
    pop rdi
    pop rsi
    ret

copy_string:
    push rsi
    push rdi
    mov rsi, rcx
    mov rdi, rdx
.copy_next:
    mov al, [rsi]
    mov [rdi], al
    inc rsi
    inc rdi
    test al, al
    jnz .copy_next
    pop rdi
    pop rsi
    ret

path_to_utf16:
    push rsi
    push rdi
    lea rsi, [rel path_buffer]
    lea rdi, [rel path16]
.convert_path:
    movzx eax, byte [rsi]
    mov [rdi], ax
    inc rsi
    add rdi, 2
    test al, al
    jnz .convert_path
    pop rdi
    pop rsi
    ret

open_path:
    push rbp
    mov rbp, rsp
    sub rsp, 48
    call path_to_utf16
    mov qword [rel opened_file], 0
    mov rax, [rel file_attributes]
    mov [rsp + 32], rax
    mov rcx, [rel root_handle]
    lea rdx, [rel opened_file]
    lea r8, [rel path16]
    mov r9, [rel file_mode]
    mov rax, [rcx + 8]
    call rax
    add rsp, 48
    pop rbp
    ret

get_file_info:
    sub rsp, 40
    mov qword [rel file_info_size], 1024
    mov rcx, [rel opened_file]
    lea rdx, [rel file_info_guid]
    lea r8, [rel file_info_size]
    lea r9, [rel file_info_buffer]
    mov rax, [rcx + 64]
    call rax
    add rsp, 40
    ret

close_opened_file:
    sub rsp, 40
    mov rcx, [rel opened_file]
    test rcx, rcx
    jz .no_handle
    mov qword [rel opened_file], 0
    mov rax, [rcx + 16]
    call rax
    add rsp, 40
    ret
.no_handle:
    add rsp, 40
    ret

list_directory:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    mov qword [rel file_mode], 1
    mov qword [rel file_attributes], 0
    call open_path
    test rax, rax
    jnz .not_found
    call get_file_info
    test rax, rax
    jnz .not_directory
    test qword [rel file_info_buffer + 72], 0x10
    jz .not_directory

    mov rcx, [rel opened_file]
    xor edx, edx
    mov rax, [rcx + 56]
    call rax
    test rax, rax
    jnz .read_error
    mov dword [rel ls_count], 0
.read_entry:
    mov qword [rel file_io_size], 1024
    mov rcx, [rel opened_file]
    lea rdx, [rel file_io_size]
    lea r8, [rel dir_buffer]
    mov rax, [rcx + 32]
    call rax
    test rax, rax
    jnz .read_error
    cmp qword [rel file_io_size], 0
    je .listed
    inc dword [rel ls_count]
    test qword [rel dir_buffer + 72], 0x10
    jz .print_name
    lea rcx, [rel directory_marker]
    call print_ascii
.print_name:
    lea rcx, [rel dir_buffer + 80]
    call print_z
    lea rcx, [rel newline]
    call print_z
    jmp .read_entry
.listed:
    cmp dword [rel ls_count], 0
    jne .close
    lea rcx, [rel empty_directory]
    call print_ascii
    jmp .close
.read_error:
    call close_opened_file
    lea rcx, [rel directory_read_error]
    call print_ascii
    jmp .done
.not_directory:
    call close_opened_file
    lea rcx, [rel not_a_directory]
    call print_ascii
    jmp .done
.not_found:
    lea rcx, [rel path_not_found]
    call print_ascii
    jmp .done
.close:
    call close_opened_file
.done:
    add rsp, 32
    pop rbp
    ret

run_editor:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    mov dword [rel editor_dirty], 0
    call render_editor

.read_editor_key:
    call read_key
    cmp eax, 15
    je .save
    cmp eax, 19
    je .save
    cmp eax, 24
    je .exit
    cmp eax, 13
    je .insert_newline
    cmp eax, 8
    je .backspace
    cmp eax, 32
    jb .read_editor_key
    cmp eax, 126
    ja .read_editor_key
    cmp dword [rel editor_length], 4095
    jae .buffer_full

    mov ecx, [rel editor_length]
    lea rdx, [rel editor_buffer]
    mov [rdx + rcx], al
    inc ecx
    mov [rel editor_length], ecx
    mov byte [rdx + rcx], 0
    mov dword [rel editor_dirty], 1
    call render_editor
    jmp .read_editor_key

.insert_newline:
    cmp dword [rel editor_length], 4093
    ja .buffer_full
    mov ecx, [rel editor_length]
    lea rdx, [rel editor_buffer]
    mov byte [rdx + rcx], 13
    inc ecx
    mov byte [rdx + rcx], 10
    inc ecx
    mov [rel editor_length], ecx
    mov byte [rdx + rcx], 0
    mov dword [rel editor_dirty], 1
    call render_editor
    jmp .read_editor_key

.backspace:
    cmp dword [rel editor_length], 0
    je .read_editor_key
    dec dword [rel editor_length]
    mov ecx, [rel editor_length]
    lea rdx, [rel editor_buffer]
    mov byte [rdx + rcx], 0
    mov dword [rel editor_dirty], 1
    call render_editor
    jmp .read_editor_key

.buffer_full:
    lea rcx, [rel editor_buffer_full]
    call print_ascii
    jmp .read_editor_key

.save:
    call save_editor
    test rax, rax
    jnz .save_failed
    mov dword [rel editor_dirty], 0
    call render_editor
    lea rcx, [rel editor_saved]
    call print_ascii
    jmp .read_editor_key
.save_failed:
    mov eax, [rel save_error_stage]
    cmp eax, 1
    je .save_info_failed
    cmp eax, 2
    je .save_position_failed
    cmp eax, 5
    je .save_write_api_failed
    cmp eax, 6
    je .save_short_write
    lea rcx, [rel editor_flush_failed]
    call print_ascii
    jmp .save_status
.save_info_failed:
    lea rcx, [rel editor_info_failed]
    call print_ascii
    jmp .save_status
.save_position_failed:
    lea rcx, [rel editor_position_failed]
    call print_ascii
    jmp .save_status
.save_write_api_failed:
    lea rcx, [rel editor_write_api_failed]
    call print_ascii
    jmp .save_status
.save_short_write:
    lea rcx, [rel editor_short_write]
    call print_ascii
    lea rcx, [rel editor_requested_prefix]
    call print_ascii
    mov rax, [rel save_requested_size]
    call print_hex64
    lea rcx, [rel newline]
    call print_z
    lea rcx, [rel editor_written_prefix]
    call print_ascii
    mov rax, [rel file_io_size]
    call print_hex64
    lea rcx, [rel newline]
    call print_z
    jmp .save_status
.save_status:
    mov rax, [rel save_error_status]
    test rax, rax
    jz .read_editor_key
    lea rcx, [rel editor_status_prefix]
    call print_ascii
    mov rax, [rel save_error_status]
    call print_hex64
    lea rcx, [rel newline]
    call print_z
    jmp .read_editor_key
.exit:
    cmp dword [rel editor_dirty], 0
    je .exit_editor
    lea rcx, [rel editor_unsaved]
    call print_ascii
    jmp .read_editor_key
.exit_editor:
    lea rcx, [rel newline]
    call print_z
    lea rcx, [rel editor_exited]
    call print_ascii
    add rsp, 32
    pop rbp
    ret

render_editor:
    push rbp
    mov rbp, rsp
    push rsi
    sub rsp, 40

    mov rcx, [rel console_out]
    mov rax, [rcx + 48]
    call rax
    lea rcx, [rel editor_title]
    call print_ascii
    lea rcx, [rel path_buffer]
    call print_ascii
    lea rcx, [rel newline]
    call print_z
    cmp dword [rel editor_length], 0
    je .cursor
    lea rcx, [rel editor_buffer]
    call print_ascii
.cursor:
    lea rcx, [rel editor_cursor_marker]
    call print_ascii
    lea rcx, [rel newline]
    call print_z

    mov dword [rel editor_display_line], 1
    mov dword [rel editor_display_column], 1
    lea rsi, [rel editor_buffer]
    mov ecx, [rel editor_length]
.scan_content:
    test ecx, ecx
    jz .show_position
    mov al, [rsi]
    inc rsi
    dec ecx
    cmp al, 10
    je .next_line
    cmp al, 13
    je .scan_content
    inc dword [rel editor_display_column]
    jmp .scan_content
.next_line:
    inc dword [rel editor_display_line]
    mov dword [rel editor_display_column], 1
    jmp .scan_content
.show_position:
    lea rcx, [rel editor_line_prefix]
    call print_ascii
    mov eax, [rel editor_display_line]
    call print_u32
    lea rcx, [rel editor_column_prefix]
    call print_ascii
    mov eax, [rel editor_display_column]
    call print_u32
    lea rcx, [rel newline]
    call print_z
    lea rcx, [rel editor_help]
    call print_ascii

    add rsp, 40
    pop rsi
    pop rbp
    ret

save_editor:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    mov qword [rel save_error_status], 0

    mov dword [rel save_error_stage], 2
    mov rcx, [rel opened_file]
    xor edx, edx
    mov rax, [rcx + 56]
    call rax
    test rax, rax
    jz .positioned
    mov [rel save_error_status], rax
    jmp .done

.positioned:
    mov eax, [rel editor_length]
    mov [rel file_io_size], rax
    mov [rel save_requested_size], rax
    mov dword [rel save_error_stage], 5
    test eax, eax
    jz .set_file_size
    mov rcx, [rel opened_file]
    lea rdx, [rel file_io_size]
    lea r8, [rel editor_buffer]
    mov rax, [rcx + 40]
    call rax
    test rax, rax
    jz .write_status_ok
    mov [rel save_error_status], rax
    jmp .done
.write_status_ok:
    mov eax, [rel editor_length]
    cmp [rel file_io_size], rax
    jne .write_failed

.set_file_size:
    mov dword [rel save_error_stage], 1
    mov eax, [rel editor_length]
    mov [rel file_info_buffer + 8], rax
    mov rcx, [rel opened_file]
    lea rdx, [rel file_info_guid]
    mov r8, [rel file_info_size]
    lea r9, [rel file_info_buffer]
    mov rax, [rcx + 72]
    call rax
    test rax, rax
    jz .info_updated
    mov [rel save_error_status], rax
    jmp .done

.info_updated:
    mov dword [rel save_error_stage], 4
    mov rcx, [rel opened_file]
    mov rax, [rcx + 80]
    call rax
    test rax, rax
    jz .done
    mov [rel save_error_status], rax
.done:
    add rsp, 32
    pop rbp
    ret
.write_failed:
    mov dword [rel save_error_stage], 6
    mov rax, 1
    jmp .done
; Convert a NUL-terminated ASCII string to UTF-16 for UEFI.
print_ascii:
    push rsi
    push rdi
    sub rsp, 40
    mov rsi, rcx
    lea rdi, [rel wide_buffer]
.convert_next:
    movzx eax, byte [rsi]
    mov [rdi], ax
    inc rsi
    add rdi, 2
    test al, al
    jnz .convert_next
    lea rcx, [rel wide_buffer]
    call print_z
    add rsp, 40
    pop rdi
    pop rsi
    ret

print_hex64:
    push rbx
    push rsi
    push rdi
    sub rsp, 32
    mov rbx, rax
    lea rdi, [rel debug_hex_buffer]
    mov byte [rdi], '0'
    mov byte [rdi + 1], 'x'
    lea rsi, [rel hex_digits]
    mov ecx, 16
.convert_digit:
    mov rax, rbx
    shr rax, 60
    mov al, [rsi + rax]
    mov [rdi + 2], al
    shl rbx, 4
    inc rdi
    dec ecx
    jnz .convert_digit
    mov byte [rdi + 2], 0
    lea rcx, [rel debug_hex_buffer]
    call print_ascii
    add rsp, 32
    pop rdi
    pop rsi
    pop rbx
    ret

print_u32:
    push rbx
    push rdi
    sub rsp, 40
    mov ebx, eax
    lea rdi, [rel decimal_buffer + 10]
    mov byte [rdi], 0
    mov ecx, 10
.convert_digit:
    mov eax, ebx
    xor edx, edx
    div ecx
    add dl, '0'
    dec rdi
    mov [rdi], dl
    mov ebx, eax
    test ebx, ebx
    jnz .convert_digit
    mov rcx, rdi
    call print_ascii
    add rsp, 40
    pop rdi
    pop rbx
    ret

print_z:
    push rsi
    sub rsp, 32
    mov rsi, rcx
    mov rcx, [rel console_out]
    mov rdx, rsi
    mov rax, [rcx + 8]
    call rax
    add rsp, 32
    pop rsi
    ret

; Compare the first command token with a lowercase ASCII command name.
token_eq_ci:
.compare:
    movzx r8d, byte [rcx]
    movzx r9d, byte [rdx]
    test r9d, r9d
    jz .target_end
    cmp r8b, 'A'
    jb .compare_chars
    cmp r8b, 'Z'
    ja .compare_chars
    add r8b, 32
.compare_chars:
    cmp r8b, r9b
    jne .not_equal
    inc rcx
    inc rdx
    jmp .compare
.target_end:
    test r8d, r8d
    jz .equal
    cmp r8b, ' '
    jne .not_equal
.equal:
    mov eax, 1
    ret
.not_equal:
    xor eax, eax
    ret

section .rdata rdata align=2

banner:          db "SPEC terminal prototype 0.1.0", 13, 10
                 db "x86-64 UEFI shell - type help for commands.", 13, 10, 0
prompt_prefix:   db "SPEC[", 0
prompt_suffix:   db "]> ", 0
newline:         dw 13, 10, 0
erase_char:      dw 8, 32, 8, 0
help_text:       db "Commands: help, ver, cls/clear, cd, ls, lsblk, mkdir, nn, echo TEXT, nex, reboot, exit", 13, 10, 0
version_text:    db "SPEC 0.1.0 (x86-64 UEFI terminal prototype)", 13, 10, 0
nex_notice:      db "NEX loading is not implemented in 0.1.0; see docs/NEX_FORMAT.md.", 13, 10, 0
unknown_command: db "Unknown command. Type help.", 13, 10, 0
reboot_failed:   db "UEFI reset returned unexpectedly.", 13, 10, 0
exit_text:       db "Returning to UEFI firmware.", 13, 10, 0
filesystem_warning: db "Boot volume unavailable; cd, ls and nn are disabled.", 13, 10, 0
path_not_found:  db "Path not found.", 13, 10, 0
path_too_long:   db "Path is too long.", 13, 10, 0
not_a_directory: db "Not a directory.", 13, 10, 0
directory_read_error: db "Could not read directory.", 13, 10, 0
directory_ready: db "Directory ready.", 13, 10, 0
directory_create_failed: db "Could not create directory.", 13, 10, 0
lsblk_header:    db "NAME    TYPE        SIZE_BYTES          BLOCK_SIZE  REMOVABLE  RO", 13, 10, 0
lsblk_boot_prefix: db "boot0   ", 0
lsblk_partition_type: db "partition  ", 0
lsblk_disk_type: db "disk       ", 0
lsblk_block_size_prefix: db "  ", 0
lsblk_removable_prefix: db "  ", 0
lsblk_readonly_prefix: db "  ", 0
lsblk_size_overflow: db ">64-bit", 0
lsblk_no_media: db "no media", 13, 10, 0
lsblk_yes:       db "yes", 0
lsblk_no:        db "no", 0
lsblk_unavailable: db "Boot block device unavailable.", 13, 10, 0
directory_marker: db "[DIR] ", 0
empty_directory: db "(empty)", 13, 10, 0
editor_title:    db "nn - ", 0
editor_cursor_marker: db "|", 0
editor_line_prefix: db "Line ", 0
editor_column_prefix: db "  Column ", 0
editor_help:     db "Ctrl+O/Ctrl+S: save  Ctrl+X: exit  Enter: new line  Backspace: delete last character", 13, 10, 0
editor_saved:    db "Saved.", 13, 10, 0
editor_info_failed: db "Save failed while updating file size.", 13, 10, 0
editor_position_failed: db "Save failed while seeking in file.", 13, 10, 0
editor_write_api_failed: db "File write API returned an error.", 13, 10, 0
editor_short_write: db "File write was incomplete.", 13, 10, 0
editor_requested_prefix: db "Requested bytes: ", 0
editor_written_prefix: db "Written bytes: ", 0
editor_status_prefix: db "EFI status: ", 0
editor_flush_failed: db "Save failed while flushing file.", 13, 10, 0
editor_unsaved:  db "Unsaved changes. Press Ctrl+O to save before exiting.", 13, 10, 0
editor_exited:   db "Closed editor.", 13, 10, 0
editor_buffer_full: db "Editor buffer full.", 13, 10, 0
editor_file_too_large: db "Editor supports files up to 4095 bytes.", 13, 10, 0
editor_open_failed: db "Could not open or read file.", 13, 10, 0
editor_is_directory: db "Cannot edit a directory.", 13, 10, 0
default_filename: db "NEW.TXT", 0
hex_digits:      db "0123456789ABCDEF", 0
cmd_help:        db "help", 0
cmd_ver:         db "ver", 0
cmd_cls:         db "cls", 0
cmd_clear:       db "clear", 0
cmd_cd:          db "cd", 0
cmd_ls:          db "ls", 0
cmd_lsblk:       db "lsblk", 0
cmd_mkdir:       db "mkdir", 0
cmd_nn:          db "nn", 0
cmd_echo:        db "echo", 0
cmd_nex:         db "nex", 0
cmd_reboot:      db "reboot", 0
cmd_exit:        db "exit", 0
empty_path:      db 0

align 8
loaded_image_guid:
    dd 0x5B1B31A1
    dw 0x9562, 0x11D2
    db 0x8E, 0x3F, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B
simple_fs_guid:
    dd 0x964E5B22
    dw 0x6459, 0x11D2
    db 0x8E, 0x39, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B
block_io_guid:
    dd 0x964E5B21
    dw 0x6459, 0x11D2
    db 0x8E, 0x39, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B
file_info_guid:
    dd 0x09576E92
    dw 0x6D3F, 0x11D2
    db 0x8E, 0x39, 0x00, 0xA0, 0xC9, 0x69, 0x72, 0x3B

section .data data align=8

image_handle:    dq 0
system_table:    dq 0
console_in:      dq 0
console_out:     dq 0
boot_services:   dq 0
key_event:       dq 0
wait_index:      dq 0
loaded_image:    dq 0
device_handle:  dq 0
fs_interface:    dq 0
root_handle:     dq 0
block_io_interface: dq 0
block_media:     dq 0
opened_file:     dq 0
file_mode:       dq 0
file_attributes: dq 0
file_info_size:  dq 0
file_io_size:    dq 0
line_length:     dd 0
editor_length:   dd 0
editor_dirty:    dd 0
ls_count:        dd 0
save_error_stage: dd 0
align 8
save_error_status: dq 0
save_requested_size: dq 0
filesystem_ready: db 0
align 8
key_buffer:      times 4 db 0
echo_char:       times 4 db 0
line_buffer:     times 128 db 0
echo_buffer:     times 256 db 0
wide_buffer:     times 8192 db 0
working_dir:     db 92, 0
                 times 126 db 0
path_buffer:     times 128 db 0
path16:          times 128 dw 0
file_info_buffer: times 1024 db 0
dir_buffer:      times 1024 db 0
editor_buffer:   times 4096 db 0
debug_hex_buffer: times 19 db 0
decimal_buffer:  times 11 db 0
editor_display_line: dd 0
editor_display_column: dd 0
