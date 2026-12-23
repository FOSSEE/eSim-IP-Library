$env:VERILATOR_ROOT="C:/FOSSEE/MSYS/mingw64"
$INC="-IC:/FOSSEE/MSYS/mingw64/share/verilator/include -IC:/FOSSEE/MSYS/mingw64/share/verilator/include/vltstd"

Write-Host "Compiling C++..."
g++ $INC -c C:/FOSSEE/MSYS/mingw64/share/verilator/include/verilated.cpp
g++ $INC -c C:/FOSSEE/MSYS/mingw64/share/verilator/include/verilated_vcd_c.cpp
g++ $INC -c obj_dir/Vlin_top.cpp
g++ $INC -c obj_dir/Vlin_top__Syms.cpp
g++ $INC -c obj_dir/Vlin_top__Trace.cpp
g++ $INC -c obj_dir/Vlin_top__Trace__Slow.cpp
g++ $INC -c obj_dir/Vlin_top___024root.cpp
g++ $INC -c obj_dir/Vlin_top___024root__Slow.cpp
g++ $INC -c sim_main.cpp -Iobj_dir

g++ *.o -o sim.exe

Write-Host "Running simulation..."
./sim.exe
