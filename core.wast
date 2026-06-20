(module

  (memory 2)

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
    ;;call $page2max_simd32i_unroll0
    call $page2max_simd32i_unroll16
  )

  (func $t0a (export "t0a_page2max_simd32i_zeros") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 0x0001_0000
    call $page2max_simd32i
    v128.const i64x2 0 0
    i32x4.eq
    i32x4.all_true
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t0b (export "t0b_page2max_simd32i_single") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 0x0001_0000
    i32.const 42
    i32.store

    i32.const 0x0001_0000
    call $page2max_simd32i
    call $vec2max32i
    i32.const 42
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t0c (export "t0c_page2max_simd32i_4x32i") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 0x0001_0000
    v128.const i32x4 0 1 2 3
    v128.store

    i32.const 0x0001_0000
    call $page2max_simd32i
    call $vec2max32i
    i32.const 3
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t0d (export "t0d_page2max_simd32i_seq16384") (result i32)
    (local $i i32)

    i32.const 0
    local.set $i

    loop
      i32.const 0x0001_0000
      local.get $i
      i32.const 2
      i32.shl
      i32.add
      local.get $i
      i32.store

      local.get $i
      i32.const 1
      i32.add
      local.tee $i

      i32.const 16384
      i32.lt_u
      br_if 0
    end

    i32.const 0x0001_0000
    call $page2max_simd32i
    call $vec2max32i
    i32.const 16383
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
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

  (func $t10 (export "t10_buf2max32i_empty") (result i32)
    i32.const 0 ;; dummy
    i32.const 0
    call $buf2max32i4scalar
    i32.const 0
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t11 (export "t11_buf2max32i_single") (result i32)
    i32.const 0x0001_0000
    i32.const 42
    i32.store

    i32.const 0x0001_0000
    i32.const 4
    call $buf2max32i4scalar
    i32.const 42
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t12 (export "t12_buf2max32i_4x32i") (result i32)
    i32.const 0x0001_0000
    v128.const i32x4 0 1 2 3
    v128.store

    i32.const 0x0001_0000
    i32.const 16
    call $buf2max32i4scalar
    i32.const 3
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t13 (export "t13_buf2max32i_16383") (result i32)
    (local $i i32)

    i32.const 0
    local.set $i

    loop
      i32.const 0x0001_0000
      local.get $i
      i32.const 2
      i32.shl
      i32.add
      local.get $i
      i32.store

      local.get $i
      i32.const 1
      i32.add
      local.set $i

      local.get $i
      i32.const 16384
      i32.lt_u
      br_if 0
    end

    i32.const 0x0001_0000
    i32.const 65536
    call $buf2max32i4scalar
    i32.const 16383
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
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

  (func $t20 (export "t20_buf2max32i_empty") (result i32)
    i32.const 0 ;; dummy
    i32.const 0
    call $buf2max32i
    call $maxtyp_is_null
    i32.eqz
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t21 (export "t21_buf2max32i_single") (result i32)
    i32.const 0x0001_0000
    i32.const 42
    i32.store

    i32.const 0x0001_0000
    i32.const 4
    call $buf2max32i
    call $maxtyp_get_int
    i32.const 42
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t22 (export "t22_buf2max32i_4x32i") (result i32)
    i32.const 0x0001_0000
    v128.const i32x4 0 1 2 3
    v128.store

    i32.const 0x0001_0000
    i32.const 16
    call $buf2max32i
    call $maxtyp_get_int
    i32.const 3
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t23 (export "t23_buf2max32i_16384") (result i32)
    (local $i i32)

    i32.const 0
    local.set $i

    loop
      i32.const 0x0001_0000
      local.get $i
      i32.const 2
      i32.shl
      i32.add
      local.get $i
      i32.store

      local.get $i
      i32.const 1
      i32.add
      local.set $i

      local.get $i
      i32.const 16384
      i32.lt_u
      br_if 0
    end

    i32.const 0x0001_0000
    i32.const 65536
    call $buf2max32i
    call $maxtyp_get_vec
    call $vec2max32i
    i32.const 16383
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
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

  (func $t30 (export "t30_maxtyp2buf_null") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    call $maxtyp_new_nul
    i32.const 0x0001_0000
    call $maxtyp2buf

    i32.const 0x0001_0000
    i32.load
    i32.const 0
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t31 (export "t31_maxtyp2buf_vec") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    v128.const i32x4 0 1 2 3
    call $maxtyp_new_vec
    i32.const 0x0001_0000
    call $maxtyp2buf

    i32.const 0x0001_0000
    i32.load
    i32.const 3
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

  (func $t32 (export "t32_maxtyp2buf_int") (result i32)
    i32.const 0x0001_0000
    i32.const 0
    i32.const 65536
    memory.fill

    i32.const 42
    call $maxtyp_new_int
    i32.const 0x0001_0000
    call $maxtyp2buf

    i32.const 0x0001_0000
    i32.load
    i32.const 42
    i32.ne
    if
      i32.const 1
      return
    end

    i32.const 0
  )

)

(assert_return (invoke "max32i" (i32.const 0) (i32.const 0)) (i32.const 0))
(assert_return (invoke "max32i" (i32.const 1) (i32.const 0)) (i32.const 1))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 0)) (i32.const 2))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 1)) (i32.const 2))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 2)) (i32.const 2))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 3)) (i32.const 3))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 4)) (i32.const 4))
(assert_return (invoke "max32i" (i32.const 2) (i32.const 5)) (i32.const 5))
(assert_return (invoke "max32i" (i32.const 2) (i32.const -5)) (i32.const 2))
(assert_return (invoke "max32i" (i32.const 0) (i32.const -5)) (i32.const 0))

(assert_return (invoke "vec2max32i" (v128.const i32x4 0 0 0 0)) (i32.const 0))
(assert_return (invoke "vec2max32i" (v128.const i32x4 0 1 2 3)) (i32.const 3))
(assert_return (invoke "vec2max32i" (v128.const i32x4 4 5 6 7)) (i32.const 7))
(assert_return (invoke "vec2max32i" (v128.const i32x4 4 5 6 -7)) (i32.const 6))

(assert_return (invoke "t0a_page2max_simd32i_zeros") (i32.const 0))
(assert_return (invoke "t0b_page2max_simd32i_single") (i32.const 0))
(assert_return (invoke "t0c_page2max_simd32i_4x32i") (i32.const 0))
(assert_return (invoke "t0d_page2max_simd32i_seq16384") (i32.const 0))

(assert_return (invoke "t10_buf2max32i_empty") (i32.const 0))
(assert_return (invoke "t11_buf2max32i_single") (i32.const 0))
(assert_return (invoke "t12_buf2max32i_4x32i") (i32.const 0))
(assert_return (invoke "t13_buf2max32i_16383") (i32.const 0))

(assert_return (invoke "t20_buf2max32i_empty") (i32.const 0))
(assert_return (invoke "t21_buf2max32i_single") (i32.const 0))
(assert_return (invoke "t22_buf2max32i_4x32i") (i32.const 0))
(assert_return (invoke "t23_buf2max32i_16384") (i32.const 0))

(assert_return (invoke "maxtyp_merge_v"
  (v128.const i64x2 0 0) (i32.const 0) (v128.const i64x2 0 0))
  (v128.const i64x2 0 0) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge_v"
  (v128.const i32x4 0 1 2 3) (i32.const 0) (v128.const i32x4 0 0 0 0))
  (v128.const i32x4 0 1 2 3) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge_v"
  (v128.const i32x4 4 5 6 7) (i32.const 0) (v128.const i32x4 0 0 0 0))
  (v128.const i32x4 4 5 6 7) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge_v"
  (v128.const i32x4 4 5 6 7) (i32.const 0) (v128.const i32x4 8 9 0 1))
  (v128.const i32x4 4 5 6 7) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge_v"
  (v128.const i32x4 4 5 6 7) (i32.const 1) (v128.const i32x4 8 9 0 1))
  (v128.const i32x4 8 9 6 7) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge_v"
  (v128.const i32x4 4 5 6 7) (i32.const 2) (v128.const i32x4 8 9 0 1))
  (v128.const i32x4 8 0 0 0) (i32.const 2)
)

(assert_return (invoke "maxtyp_merge_i"
  (i32.const 0) (i32.const 0) (v128.const i32x4 0 0 0 0))
  (v128.const i32x4 0 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 1) (i32.const 0) (v128.const i32x4 0 0 0 0))
  (v128.const i32x4 1 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 0) (v128.const i32x4 0 0 0 0))
  (v128.const i32x4 2 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 1) (v128.const i32x4 1 0 0 0))
  (v128.const i32x4 2 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 1) (v128.const i32x4 2 0 0 0))
  (v128.const i32x4 2 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 1) (v128.const i32x4 3 0 0 0))
  (v128.const i32x4 3 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 2) (v128.const i32x4 3 0 0 0))
  (v128.const i32x4 3 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 2) (v128.const i32x4 3 4 5 6))
  (v128.const i32x4 3 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge_i"
  (i32.const 2) (i32.const 1) (v128.const i32x4 3 4 5 6))
  (v128.const i32x4 6 0 0 0) (i32.const 2)
)

(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 0 0 0) (i32.const 0)
  (v128.const i32x4 0 0 0 0) (i32.const 0))
  (v128.const i32x4 0 0 0 0) (i32.const 0)
)
(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 1 2 3) (i32.const 1)
  (v128.const i32x4 0 0 0 0) (i32.const 0))
  (v128.const i32x4 0 1 2 3) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 1 2 3) (i32.const 1)
  (v128.const i32x4 4 5 6 7) (i32.const 0))
  (v128.const i32x4 0 1 2 3) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 1 2 3) (i32.const 1)
  (v128.const i32x4 4 5 6 7) (i32.const 1))
  (v128.const i32x4 4 5 6 7) (i32.const 1)
)
(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 1 2 3) (i32.const 2)
  (v128.const i32x4 4 5 6 7) (i32.const 1))
  (v128.const i32x4 7 0 0 0) (i32.const 2)
)
(assert_return (invoke "maxtyp_merge"
  (v128.const i32x4 0 1 2 3) (i32.const 2)
  (v128.const i32x4 4 5 6 7) (i32.const 2))
  (v128.const i32x4 4 0 0 0) (i32.const 2)
)

(assert_return (invoke "t30_maxtyp2buf_null") (i32.const 0))
(assert_return (invoke "t31_maxtyp2buf_vec") (i32.const 0))
(assert_return (invoke "t32_maxtyp2buf_int") (i32.const 0))
