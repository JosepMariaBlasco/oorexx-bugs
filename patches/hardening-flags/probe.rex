/* calls, strings, stems, objects */
numeric digits 9
call random 1,2,42
s = 0
do i = 1 to 1500000; s = s + f(i); end
t = .stem~new
do i = 1 to 400000; t[i // 5000] = substr('abcdefghij' || i, 3, 5) || left(i, 4); end
m = .mutableBuffer~new
do i = 1 to 400000; m~append(d2x(i), ' '); end
w = words(m~string)
o = .p~new
do i = 1 to 1000000; o~inc; end
a = .array~new
do i = 1 to 200000; a~append(random(1, 100000)); end
a~sort
say s w o~n a~items
::routine f; return arg(1) // 7
::class p; ::attribute n; ::method init; expose n; n = 0; ::method inc; expose n; n += 1
