`timescale 1ns/1ps
`include "apb_values.svh"

// Модуль верхнего уровня: соединяет APB master и APB slave,
// формирует синхросигнал и сброс и выполняет проверки.
// PART = 1 - проверка логики из части 1 задания (hAAAA_AAAA / h5555_5555),
// PART = 2 - запись и чтение личных данных (часть 2 задания).
module tb_top;

  parameter PART = 2;
  parameter p_device_offset = 32'h7000_0000;  // базовый адрес slave

  logic        pclk;
  logic        presetn;
  logic        psel;
  logic        penable;
  logic        pwrite;
  logic [31:0] paddr;
  logic [31:0] pwdata;
  wire  [31:0] prdata;
  wire         pready;
  wire         pslverr;

  int errors = 0;

  apb_master u_master
  (
    .pclk(pclk), .pready(pready), .pslverr(pslverr), .prdata(prdata),
    .psel(psel), .penable(penable), .pwrite(pwrite), .paddr(paddr), .pwdata(pwdata)
  );

  apb_slave #(.REG0_PATTERN(PART == 1)) u_slave
  (
    .pclk(pclk), .presetn(presetn), .paddr(paddr), .pwdata(pwdata),
    .psel(psel), .penable(penable), .pwrite(pwrite),
    .pready(pready), .pslverr(pslverr), .prdata(prdata)
  );

  // синхросигнал с периодом 20 нс
  always #10ns pclk = ~pclk;

  // запись, затем чтение того же адреса и сравнение с ожидаемым значением
  task check(input [31:0] offset, input [31:0] wdata, input [31:0] expected);
    logic [31:0] rdata;
    logic        werr, rerr;
    u_master.apb_write(p_device_offset + offset, wdata, werr);
    u_master.apb_read (p_device_offset + offset, rdata, rerr);
    if (werr || rerr || rdata !== expected)
    begin
      errors++;
      $display("CHECK FAIL: offset 0x%h write 0x%h read 0x%h expected 0x%h", offset, wdata, rdata, expected);
    end
    else
      $display("CHECK OK:   offset 0x%h write 0x%h read 0x%h", offset, wdata, rdata);
  endtask

  // чтение без записи и сравнение
  task read_check(input [31:0] offset, input [31:0] expected);
    logic [31:0] rdata;
    logic        rerr;
    u_master.apb_read(p_device_offset + offset, rdata, rerr);
    if (rerr || rdata !== expected)
    begin
      errors++;
      $display("CHECK FAIL: offset 0x%h read 0x%h expected 0x%h", offset, rdata, expected);
    end
    else
      $display("CHECK OK:   offset 0x%h read 0x%h", offset, rdata);
  endtask

  // обращение к несуществующему регистру: slave должен ответить pslverr = 1
  task error_check(input [31:0] offset);
    logic err;
    u_master.apb_write(p_device_offset + offset, 32'hDEAD_BEEF, err);
    if (err !== 1'b1)
    begin
      errors++;
      $display("CHECK FAIL: offset 0x%h - pslverr expected", offset);
    end
    else
      $display("CHECK OK:   offset 0x%h - pslverr = 1", offset);
  endtask

  initial
  begin
    $timeformat(-9, 0, " ns", 8);       // время в сообщениях - в наносекундах
    pclk    = 1'b0;
    presetn = 1'b1;
    repeat (5) @(posedge pclk);
    presetn = 1'b0;                     // сброс
    repeat (5) @(posedge pclk);
    presetn = 1'b1;
    repeat (5) @(posedge pclk);

    if (PART == 1)
    begin
      $display("=== PART 1: register 0x0 = hAAAA_AAAA / h5555_5555 ===");
      check(32'h0, 32'h1234_5678, 32'hAAAA_AAAA);   // младший бит 0
      check(32'h0, 32'h0000_0001, 32'h5555_5555);   // младший бит 1
      check(32'h0, 32'h0000_0000, 32'hAAAA_AAAA);   // снова 0
      repeat (3) @(posedge pclk);
      read_check(32'h0, 32'hAAAA_AAAA);             // значение сохраняется
    end
    else
    begin
      $display("=== PART 2: personal data ===");
      check(32'h0, `STUDENT_NUMBER,  `STUDENT_NUMBER);   // номер в списке
      check(32'h4, `STUDENT_DATE,    `STUDENT_DATE);     // дата
      check(32'h8, `STUDENT_SURNAME, `STUDENT_SURNAME);  // фамилия
      check(32'hC, `STUDENT_NAME,    `STUDENT_NAME);     // имя
      // повторное чтение всех регистров: значения не изменились
      read_check(32'h0, `STUDENT_NUMBER);
      read_check(32'h4, `STUDENT_DATE);
      read_check(32'h8, `STUDENT_SURNAME);
      read_check(32'hC, `STUDENT_NAME);
      error_check(32'h10);                               // нет такого регистра
    end

    repeat (5) @(posedge pclk);
    if (errors == 0)
      $display("=== RESULT: PASS (PART %0d) ===", PART);
    else
      $display("=== RESULT: FAIL, errors = %0d (PART %0d) ===", errors, PART);
    $stop();
  end

endmodule
