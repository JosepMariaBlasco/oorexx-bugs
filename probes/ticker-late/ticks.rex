/* How late each notification of a Ticker of 0.27 s comes, and how many come
   in SysSleep(1): what Ticker.testGroup, test_ticker_three_args_timespan_trigger_multiple,
   expects to be 3. */
numeric digits 18
tally. = 0
do i = 1 to 60
  w = .waiter~new
  t0 = .DateTime~new
  w~t0 = t0
  ticker = .Ticker~new(.TimeSpan~fromMicroseconds(270000), w, "x")
  call SysSleep 1
  n = w~times~items
  slept = (.DateTime~new - t0)~totalMicroseconds % 1000
  ticker~cancel
  tally.n += 1
  say right(i, 2) "ticks" n "slept" slept "ms; at" w~times~makeString("L", " ")
end
do n = 0 to 4; say n "ticks:" tally.n; end

::class waiter inherit AlarmNotification
::attribute times
::attribute t0
::method init
  expose times
  times = .array~new
::method triggered unguarded
  expose times t0
  times~append((.DateTime~new - t0)~totalMicroseconds % 1000)
::method cancel unguarded
