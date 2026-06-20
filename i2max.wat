(module

  (import "wasi_snapshot_preview1" "proc_exit" (func $proc_exit (param i32)))

  (import "wasi_snapshot_preview1" "fd_read"
    (func $fd_read (param i32 i32 i32 i32) (result i32)))

  (import "wasi_snapshot_preview1" "fd_write"
    (func $fd_write (param i32 i32 i32 i32) (result i32)))

  (global $STDIN i32 (i32.const 0))
  (global $STDOUT i32 (i32.const 1))
  (global $STDERR i32 (i32.const 2))

  (global $FD_READ_IOVEC_PTR i32 (i32.const 0x0001_0000))
  (global $FD_READ_IOBUF_PTR i32 (i32.const 0x0002_0000))
  (global $FD_READ_BREAD_PTR i32 (i32.const 0x0003_0000))

  (global $FD_WRIT_IOVEC_PTR i32 (i32.const 0x0004_0000))
  (global $FD_WRIT_IOBUF_PTR i32 (i32.const 0x0005_0000))
  (global $FD_WRIT_BWRIT_PTR i32 (i32.const 0x0006_0000))

  (memory (export "memory") 7)

  (func $io_fd2buf
    (param $ptr2buf i32)
    (param $fd i32)
    (param $iovec_ptr i32)
    (param $bread_ptr i32)
    (param $len i32)

    (result i32) ;; num bytes read

    ;; setup the iovec
    local.get $iovec_ptr
    local.get $ptr2buf
    i32.store
    local.get $iovec_ptr
    local.get $len
    i32.store offset=4

    local.get $fd
    local.get $iovec_ptr
    i32.const 1 ;; single buffer
    local.get $bread_ptr
    call $fd_read
    i32.const 0
    i32.ne
    if
      i32.const 1
      call $proc_exit
    end

    local.get $bread_ptr
    i32.load
  )

  (func $io_fd2page_full_try
    (param $ptr2page i32)
    (param $fd i32)
    (param $iovec_ptr i32)
    (param $bread_ptr i32)

    (result i32) ;; num bytes read

    (local $bytes_read_tot i32)
    (local $bytes_read_cur i32)

    (local $ptr i32)

    (local $bytes2read i32)

    i32.const 0
    local.set $bytes_read_tot

    i32.const 0
    local.set $bytes_read_cur

    loop
      i32.const 65536
      local.get $bytes_read_tot
      i32.eq
      ;; return when fully read
      if
        i32.const 65536
        return
      end

      ;; compute the ptr
      local.get $ptr2page
      local.get $bytes_read_tot
      i32.add
      local.set $ptr

      ;; compute bytes2read
      i32.const 65536
      local.get $bytes_read_tot
      i32.sub
      local.set $bytes2read

      local.get $ptr
      local.get $fd
      local.get $iovec_ptr
      local.get $bread_ptr
      local.get $bytes2read
      call $io_fd2buf
      local.tee $bytes_read_cur
      i32.eqz
      ;; return on EOF
      if
        local.get $bytes_read_tot
        return
      end

      ;; update the tot
      local.get $bytes_read_cur
      local.get $bytes_read_tot
      i32.add
      local.set $bytes_read_tot

      br 0
    end

    unreachable
  )

  (func $max32i (export "max32i") (param $x i32) (param $y i32) (result i32)
    local.get $x
    local.get $y
    local.get $x
    local.get $y
    i32.gt_s
    select
  )

  (func $vec2max32i (export "vec2max32i") (param $v v128) (result i32)
    local.get $v
    i32x4.extract_lane 0
    local.get $v
    i32x4.extract_lane 1
    call $max32i

    local.get $v
    i32x4.extract_lane 2
    local.get $v
    i32x4.extract_lane 3
    call $max32i

    call $max32i
  )

  (func $page2max_simd32i_unroll16 (param $ptr2page i32) (result v128)
    (local $end_ptr i32)
    (local $cur_ptr i32)

    (local $max v128)

    local.get $ptr2page
    i32.const 65536
    i32.add
    local.set $end_ptr

    local.get $ptr2page
    local.set $cur_ptr

    local.get $ptr2page
    v128.load
    local.set $max

    loop
      local.get $end_ptr
      local.get $cur_ptr
      i32.le_u
      if
        local.get $max
        return
      end

      ;; max for vec 0, 1, 2, 3
      local.get $cur_ptr
      v128.load offset=0
      local.get $cur_ptr
      v128.load offset=16
      i32x4.max_s
      local.get $cur_ptr
      v128.load offset=32
      local.get $cur_ptr
      v128.load offset=48
      i32x4.max_s
      i32x4.max_s
      ;; max for vec 4, 5, 6, 7
      local.get $cur_ptr
      v128.load offset=64
      local.get $cur_ptr
      v128.load offset=80
      i32x4.max_s
      local.get $cur_ptr
      v128.load offset=96
      local.get $cur_ptr
      v128.load offset=112
      i32x4.max_s
      i32x4.max_s
      i32x4.max_s

      ;; max for vec 8,9,a,b
      local.get $cur_ptr
      v128.load offset=128
      local.get $cur_ptr
      v128.load offset=144
      i32x4.max_s
      local.get $cur_ptr
      v128.load offset=160
      local.get $cur_ptr
      v128.load offset=176
      i32x4.max_s
      i32x4.max_s
      ;; max for vec c,d,e,f
      local.get $cur_ptr
      v128.load offset=192
      local.get $cur_ptr
      v128.load offset=208
      i32x4.max_s
      local.get $cur_ptr
      v128.load offset=224
      local.get $cur_ptr
      v128.load offset=240
      i32x4.max_s
      i32x4.max_s
      i32x4.max_s

      i32x4.max_s
      local.get $max
      i32x4.max_s
      local.set $max

      local.get $cur_ptr
      i32.const 256
      i32.add
      local.set $cur_ptr

      br 0
    end

    unreachable
  )

  (func $page2max_simd32i_unroll0 (param $ptr2page i32) (result v128)
    (local $end_ptr i32)
    (local $cur_ptr i32)

    (local $max v128)

    local.get $ptr2page
    i32.const 65536
    i32.add
    local.set $end_ptr

    local.get $ptr2page
    local.set $cur_ptr

    local.get $ptr2page
    v128.load
    local.set $max

    loop
      local.get $end_ptr
      local.get $cur_ptr
      i32.le_u
      if
        local.get $max
        return
      end

      local.get $cur_ptr
      v128.load
      local.get $max
      i32x4.max_s
      local.set $max

      local.get $cur_ptr
      i32.const 16
      i32.add
      local.set $cur_ptr

      br 0
    end

    unreachable
  )

  (func $page2max_simd32i (param $ptr2page i32) (result v128)
    local.get $ptr2page
    call $page2max_simd32i_unroll0
    ;;call $page2max_simd32i_unroll16
  )

  (func $buf2max32i4scalar (param $buf i32) (param $byte_len i32) (result i32)
    (local $max i32)
    (local $cnt i32)

    (local $end_ptr i32)
    (local $cur_ptr i32)

    local.get $byte_len
    i32.const 2
    i32.shr_u
    local.tee $cnt
    i32.eqz
    ;; return the default(zero) on no data
    if
      i32.const 0
      return
    end

    local.get $buf
    i32.load
    local.set $max

    local.get $buf
    local.get $cnt
    i32.const 2
    i32.shl
    i32.add
    local.set $end_ptr

    local.get $buf
    local.set $cur_ptr

    loop
      local.get $end_ptr
      local.get $cur_ptr
      i32.le_u
      if
        local.get $max
        return
      end

      local.get $cur_ptr
      i32.load
      local.get $max
      call $max32i
      local.set $max

      local.get $cur_ptr
      i32.const 4
      i32.add
      local.set $cur_ptr

      br 0
    end

    unreachable
  )

  (global $MAX_TYP_TAG_NUL i32 (i32.const 0))
  (global $MAX_TYP_TAG_VEC i32 (i32.const 1))
  (global $MAX_TYP_TAG_INT i32 (i32.const 2))

  (func $maxtyp_new_vec (param $v v128) (result v128 i32)
    local.get $v
    global.get $MAX_TYP_TAG_VEC
  )

  (func $maxtyp_new_int (param $i i32) (result v128 i32)
    v128.const i64x2 0 0
    local.get $i
    i32x4.replace_lane 0
    global.get $MAX_TYP_TAG_INT
  )

  (func $maxtyp_new_nul (result v128 i32)
    v128.const i64x2 0 0
    global.get $MAX_TYP_TAG_NUL
  )

  (func $maxtyp_is_null (param $v v128) (param $tag i32) (result i32)
    local.get $tag
    i32.eqz
  )

  (func $maxtyp_get_int (param $v v128) (param $tag i32) (result i32)
    local.get $v
    i32x4.extract_lane 0
  )

  (func $maxtyp_get_vec (param $v v128) (param $tag i32) (result v128)
    local.get $v
  )

  (func $buf2max32i (param $buf i32) (param $len i32) (result v128 i32)
    (local $cnt i32)

    local.get $len
    i32.const 2
    i32.shr_u
    local.tee $cnt
    i32.eqz
    if
      call $maxtyp_new_nul
      return
    end

    local.get $len
    i32.const 65536
    i32.eq
    if
      local.get $buf
      call $page2max_simd32i
      call $maxtyp_new_vec
      return
    end

    local.get $buf
    local.get $len
    call $buf2max32i4scalar
    call $maxtyp_new_int
  )

  (func $io_stdin2buf2max (result v128 i32)
    (local $num_bytes_read i32)

    global.get $FD_READ_IOBUF_PTR
    global.get $STDIN
    global.get $FD_READ_IOVEC_PTR
    global.get $FD_READ_BREAD_PTR
    call $io_fd2page_full_try
    local.set $num_bytes_read

    global.get $FD_READ_IOBUF_PTR
    local.get $num_bytes_read
    call $buf2max32i
  )

  (func $maxtyp_is_vec (param $v v128) (param $tag i32) (result i32)
    local.get $tag
    global.get $MAX_TYP_TAG_VEC
    i32.eq
  )

  (func $maxtyp_is_int (param $v v128) (param $tag i32) (result i32)
    local.get $tag
    global.get $MAX_TYP_TAG_INT
    i32.eq
  )

  (func $maxtyp_merge_v (export "maxtyp_merge_v")
    (param $v v128) (param $tag i32) (param $old v128)
    (result v128 i32)

    local.get $old
    local.get $tag
    call $maxtyp_is_null
    if
      local.get $v
      call $maxtyp_new_vec
      return
    end

    local.get $old
    local.get $tag
    call $maxtyp_is_vec
    if
      local.get $v
      local.get $old
      i32x4.max_s
      call $maxtyp_new_vec
      return
    end

    local.get $old
    local.get $tag
    call $maxtyp_get_int

    local.get $v
    call $vec2max32i

    call $max32i

    call $maxtyp_new_int
  )

  (func $maxtyp_merge_i (export "maxtyp_merge_i")
    (param $i i32) (param $tag i32) (param $old v128)
    (result v128 i32)

    local.get $old
    local.get $tag
    call $maxtyp_is_null
    if
      local.get $i
      call $maxtyp_new_int
      return
    end

    local.get $old
    local.get $tag
    call $maxtyp_is_int
    if
      local.get $old
      local.get $tag
      call $maxtyp_get_int
      local.get $i
      call $max32i
      call $maxtyp_new_int
      return
    end

    local.get $old
    local.get $tag
    call $maxtyp_get_vec
    call $vec2max32i

    local.get $i

    call $max32i

    call $maxtyp_new_int
  )

  (func $maxtyp_merge (export "maxtyp_merge")
    (param $v_new v128)
    (param $t_new i32)
    (param $v_old v128)
    (param $t_old i32)

    (result v128 i32)

    local.get $v_new
    local.get $t_new
    call $maxtyp_is_null
    if
      local.get $v_old
      local.get $t_old
      return
    end

    local.get $v_new
    local.get $t_new
    call $maxtyp_is_vec
    if
      local.get $v_new
      local.get $t_old
      local.get $v_old
      call $maxtyp_merge_v
      return
    end

    local.get $v_new
    local.get $t_new
    call $maxtyp_get_int
    local.get $t_old
    local.get $v_old
    call $maxtyp_merge_i
  )

  (func $io_stdin2buf2max_all (result v128 i32)
    (local $v_old v128)
    (local $i_old i32)

    (local $v_new v128)
    (local $i_new i32)

    call $maxtyp_new_nul
    local.set $i_old
    local.set $v_old

    loop
      call $io_stdin2buf2max
      local.set $i_new
      local.set $v_new

      local.get $v_new
      local.get $i_new
      call $maxtyp_is_null
      if
        local.get $v_old
        local.get $i_old
        return
      end

      local.get $v_new
      local.get $i_new
      local.get $v_old
      local.get $i_old
      call $maxtyp_merge
      local.set $i_old
      local.set $v_old

      br 0
    end

    unreachable
  )

  (func $maxtyp2buf (param $v v128) (param $i i32) (param $ptr i32)
    local.get $v
    local.get $i
    call $maxtyp_is_null
    ;; nothing to copy
    if
      return
    end

    local.get $v
    local.get $i
    call $maxtyp_is_int
    if
      local.get $ptr
      local.get $v
      local.get $i
      call $maxtyp_get_int
      i32.store
      return
    end

    local.get $ptr

    local.get $v
    local.get $i
    call $maxtyp_get_vec
    call $vec2max32i
    i32.store
  )


  (func $io_stdin2buf2max2stdout
    (local $v v128)
    (local $i i32)

    call $io_stdin2buf2max_all
    local.set $i
    local.set $v

    local.get $v
    local.get $i
    call $maxtyp_is_null
    ;; exit 2 on no input got
    if
      i32.const 2
      call $proc_exit
      unreachable
    end

    local.get $v
    local.get $i
    global.get $FD_WRIT_IOBUF_PTR
    call $maxtyp2buf

    global.get $FD_WRIT_IOVEC_PTR
    global.get $FD_WRIT_IOBUF_PTR
    i32.store
    global.get $FD_WRIT_IOVEC_PTR
    i32.const 4 ;; 32-bit integer = 4 bytes
    i32.store offset=4

    global.get $STDOUT
    global.get $FD_WRIT_IOVEC_PTR
    i32.const 1 ;; single buffer
    global.get $FD_WRIT_BWRIT_PTR
    call $fd_write
    i32.const 0
    i32.ne
    if
      i32.const 1
      call $proc_exit
      unreachable
    end

    global.get $FD_WRIT_BWRIT_PTR
    i32.load
    i32.const 4
    i32.ne
    if
      i32.const 1
      call $proc_exit
      unreachable
    end
  )

  (func $main (export "_start")
    call $io_stdin2buf2max2stdout
  )

)
