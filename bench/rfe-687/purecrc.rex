-- CRC-32 in pure Rexx: byte-at-a-time table, 4-byte binary strings
parse arg file
numeric digits 12
t. = ""
do n = 0 to 255
  c = n
  do 8
    if c // 2 then c = bitxor(d2c(c % 2, 4), "EDB88320"x)~c2d
    else c = c % 2
  end
  t.n = d2c(c, 4)
end
data = .Stream~new(file)~charin(1, .Stream~new(file)~chars)
call time "R"
c = "FFFFFFFF"x
do i = 1 to length(data)
  idx = c2d(bitxor(right(c, 1), substr(data, i, 1)))
  c = bitxor(t.idx, "00"x || left(c, 3))
end
c = c2x(bitxor(c, "FFFFFFFF"x))
e = time("E")
say "pure Rexx" length(data) "bytes:" c format(e,3,2) "s =>" format(e * 1024 * 10, 6, 0) "s for 10 GiB"
