/* shows its arguments, and ends with 7 */
o = .syscargs~items "arguments:"
do arg over .syscargs; o = o "[" || arg || "]"; end
say o
exit 7
