`timescale 1ns/1ps

// APB master: формирует транзакции записи и чтения на шине APB.
// Транзакции запускаются из модуля верхнего уровня вызовом задач
// apb_write и apb_read (иерархический вызов u_master.apb_write(...)).
module apb_master
(
  input               pclk,     // синхросигнал
  input               pready,   // признак готовности от slave
  input               pslverr,  // признак ошибки от slave
  input        [31:0] prdata,   // прочитанные данные от slave
  output logic        psel,     // выбор устройства
  output logic        penable,  // фаза ACCESS транзакции
  output logic        pwrite,   // 1 - запись, 0 - чтение
  output logic [31:0] paddr,    // адрес обращения
  output logic [31:0] pwdata    // данные для записи
);

  // исходное состояние шины: транзакций нет
  initial
  begin
    psel    = 1'b0;
    penable = 1'b0;
    pwrite  = 1'b0;
    paddr   = '0;
    pwdata  = '0;
  end

  // Запись: фаза SETUP (psel=1, penable=0), затем фаза ACCESS (penable=1)
  // до получения pready от slave.
  task apb_write(input [31:0] addr, input [31:0] data, output logic err);
    wait ((penable == 1'b0) && (pready == 1'b0)); // шина свободна
    @(posedge pclk);
    psel   <= 1'b1;                               // SETUP
    paddr  <= addr;
    pwdata <= data;
    pwrite <= 1'b1;
    @(posedge pclk);
    penable <= 1'b1;                              // ACCESS
    @(posedge pclk);
    wait (pready == 1'b1);                        // ждём готовности slave
    err = pslverr;                                // ответ: была ли ошибка
    @(posedge pclk);
    psel    <= 1'b0;                              // конец транзакции
    penable <= 1'b0;
    pwrite  <= 1'b0;
    @(posedge pclk);
  endtask

  // Чтение: те же фазы, pwrite=0, данные снимаются с prdata при pready=1.
  task apb_read(input [31:0] addr, output logic [31:0] data, output logic err);
    wait ((penable == 1'b0) && (pready == 1'b0));
    @(posedge pclk);
    psel   <= 1'b1;                               // SETUP
    pwrite <= 1'b0;
    paddr  <= addr;
    @(posedge pclk);
    penable <= 1'b1;                              // ACCESS
    @(posedge pclk);
    wait (pready == 1'b1);
    data = prdata;                                // прочитанные данные
    err  = pslverr;
    @(posedge pclk);
    psel    <= 1'b0;
    penable <= 1'b0;
    @(posedge pclk);
  endtask

endmodule
