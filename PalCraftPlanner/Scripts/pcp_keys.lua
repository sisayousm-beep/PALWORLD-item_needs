-- Change only the first entry per line. Use unique UE4SS Key values or Windows VK numbers.
return {
    {0x1B,"close"}, -- Esc, full panel only
    {Key.F6,"toggle"}, {Key.F5,"group"}, {Key.F7,"move",-1}, {Key.F8,"move",1},
    {Key.F9,"view"}, {0xBD,"delta",-1}, {0xBB,"delta",1}, -- minus, equals
    {0x21,"delta",10}, {0x22,"delta",-10}, -- Page Up, Page Down
    {0x2D,"add"}, {0x24,"pin"}, {0x23,"bench"}, -- Insert, Home, End
}
