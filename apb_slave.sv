`timescale 1ns/1ps

// APB slave на основе заготовки из задания (с исправлениями).
// Регистры (смещение = paddr[7:0]):
//   0x0 - register_with_some_name
//   0x4 - date_reg      (дата)
//   0x8 - surname_reg   (первые 4 буквы фамилии, ASCII)
//   0xC - name_reg      (первые 4 буквы имени, ASCII)
// REG0_PATTERN = 1: запись в 0x0 работает по логике части 1 задания -
//   младший бит записываемых данных 0 -> в регистре hAAAA_AAAA, 1 -> h5555_5555;
// REG0_PATTERN = 0: в 0x0 сохраняется записанное значение как есть (часть 2).
module apb_slave
#(
  parameter REG0_PATTERN = 1
)
(
  input               pclk,     // синхросигнал
  input               presetn,  // сигнал сброса (инверсный)
  input        [31:0] paddr,    // адрес обращения
  input        [31:0] pwdata,   // данные для записи
  input               psel,     // признак выбора устройства
  input               penable,  // признак активной транзакции
  input               pwrite,   // признак операции записи
  output logic        pready,   // признак готовности от устройства
  output logic        pslverr,  // признак ошибки при обращении
  output logic [31:0] prdata    // прочитанные данные
);

  logic [31:0] register_with_some_name;
  logic [31:0] date_reg;
  logic [31:0] surname_reg;
  logic [31:0] name_reg;

  // APB FSM
  enum logic [1:0] {
    APB_SETUP,
    APB_W_ENABLE,
    APB_R_ENABLE
  } apb_st;

  always @(posedge pclk)
    if (!presetn)
    begin
      prdata                  <= '0;
      pslverr                 <= 1'b0;
      pready                  <= 1'b0;
      register_with_some_name <= 32'h0;
      date_reg                <= 32'h0;
      surname_reg             <= 32'h0;
      name_reg                <= 32'h0;
      apb_st                  <= APB_SETUP;
    end
    else
    begin
      case (apb_st)
        APB_SETUP:
        begin: apb_setup_st
          // очищаем данные, готовность и ошибку прошлой транзакции
          prdata  <= '0;
          pready  <= 1'b0;
          pslverr <= 1'b0;
          // переход в ENABLE, когда выбран slave (фаза SETUP)
          if (psel && !penable)
          begin
            if (pwrite == 1'b1)
              apb_st <= APB_W_ENABLE;
            else
              apb_st <= APB_R_ENABLE;
          end
        end: apb_setup_st

        APB_W_ENABLE:
        begin: apb_w_en_st
          // декодирование адреса и запись
          if (psel && penable && pwrite)
          begin
            pready <= 1'b1;
            case (paddr[7:0])
              8'h0: begin
                if (REG0_PATTERN)
                  register_with_some_name <= pwdata[0] ? 32'h5555_5555 : 32'hAAAA_AAAA;
                else
                  register_with_some_name <= pwdata;
                $display("%t SLAVE: WRITE addr=0x%h data=0x%h -> reg 0x0", $time, paddr, pwdata);
              end
              8'h4: begin
                date_reg <= pwdata;
                $display("%t SLAVE: WRITE addr=0x%h data=0x%h -> reg 0x4 (date)", $time, paddr, pwdata);
              end
              8'h8: begin
                surname_reg <= pwdata;
                $display("%t SLAVE: WRITE addr=0x%h data=0x%h -> reg 0x8 (surname)", $time, paddr, pwdata);
              end
              8'hC: begin
                name_reg <= pwdata;
                $display("%t SLAVE: WRITE addr=0x%h data=0x%h -> reg 0xC (name)", $time, paddr, pwdata);
              end
              default:
              begin
                pslverr <= 1'b1;
                $display("%t SLAVE: WRITE addr=0x%h - ERROR: no register", $time, paddr);
              end
            endcase
            apb_st <= APB_SETUP;
          end
        end: apb_w_en_st

        APB_R_ENABLE:
        begin: apb_r_en_st
          if (psel && penable && !pwrite)
          begin
            pready <= 1'b1;
            case (paddr[7:0])
              8'h0: begin
                prdata <= register_with_some_name;
                $display("%t SLAVE: READ  addr=0x%h data=0x%h <- reg 0x0", $time, paddr, register_with_some_name);
              end
              8'h4: begin
                prdata <= date_reg;
                $display("%t SLAVE: READ  addr=0x%h data=0x%h <- reg 0x4 (date)", $time, paddr, date_reg);
              end
              8'h8: begin
                prdata <= surname_reg;
                $display("%t SLAVE: READ  addr=0x%h data=0x%h <- reg 0x8 (surname)", $time, paddr, surname_reg);
              end
              8'hC: begin
                prdata <= name_reg;
                $display("%t SLAVE: READ  addr=0x%h data=0x%h <- reg 0xC (name)", $time, paddr, name_reg);
              end
              default:
              begin
                pslverr <= 1'b1;
                $display("%t SLAVE: READ  addr=0x%h - ERROR: no register", $time, paddr);
              end
            endcase
            apb_st <= APB_SETUP;
          end
        end: apb_r_en_st

        default:
        begin
          pslverr <= 1'b1;
          apb_st  <= APB_SETUP;
        end
      endcase
    end

endmodule
