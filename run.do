# Скрипт запуска моделирования в ModelSim.
# Из окна ModelSim:   do run.do 1   - часть 1 задания
#                     do run.do 2   - часть 2 задания
# Из командной строки: vsim -c -do "do run.do 2; quit -f"

if {$argc > 0} { set part $1 } else { set part 2 }

vlib work
vlog -sv apb_master.sv apb_slave.sv tb_top.sv
vsim -GPART=$part tb_top

if {![batch_mode]} {
  add wave -radix hex /tb_top/pclk /tb_top/presetn /tb_top/psel /tb_top/penable \
                      /tb_top/pwrite /tb_top/paddr /tb_top/pwdata /tb_top/pready \
                      /tb_top/pslverr /tb_top/prdata /tb_top/u_slave/apb_st
}

# после $stop в тестбенче продолжать выполнение скрипта
onbreak {resume}
run -all

if {![batch_mode]} { wave zoom full }
