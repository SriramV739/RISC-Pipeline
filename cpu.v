`timescale 1ps/1ps

module main();

    initial begin
        $dumpfile("cpu.vcd");
        $dumpvars(0,main);
    end

    // clock
    wire clk;
    clock c0(clk);

    reg halt = 0;

    counter ctr(halt,clk);

    // PC
    reg [15:0]pc = 16'h0000;

    // read from memory
    wire [15:0] instruction;
    wire [15:0] mem_rdata1;
    reg [15:1] mem_raddr1;
    reg [15:1] mem_waddr;
    reg [15:0] mem_wdata;
    reg mem_wen;


    mem mem0(
        clk,
        pc[15:1],
        instruction,
        mem_raddr1,
        mem_rdata1,
        mem_wen,
        mem_waddr,
        mem_wdata
    );



    //instruction stuff

    wire[3:0] op=instruction[15:12];
    wire[3:0] ra=instruction[11:8];
    wire[3:0] rb=instruction[7:4];
    wire[3:0] rt=instruction[3:0];
    wire[7:0] imm=instruction[11:4];
    wire [15:0] ext;
    assign ext={{8{imm[7]}},imm};




    //defining register stuff
    reg[3:0] reg_raddr0;
    reg[3:0] reg_raddr1;
    wire[15:0] reg_rdata0;
    wire[15:0] reg_rdata1;
    reg reg_wen;
    reg[3:0] reg_waddr;
    reg[15:0] reg_wdata;



    regs reg0(
        clk,
        reg_raddr0,
        reg_rdata0,
        reg_raddr1,
        reg_rdata1,
        reg_wen,
        reg_waddr,
        reg_wdata
    );


   

    always @(*) begin
        if(clockCount>=2) begin
            reg_wen=0;
            mem_wen=0;
            case(op) 

                8: begin
                    //movl
                    if(rt!=0) begin
                        reg_waddr=rt; 
                        reg_wen=1;
                        reg_wdata=ext;
                    end
                end
            endcase
        
        end

        

        
    end

    reg[15:0] clockCount=0;

    always @(posedge clk) begin
        clockCount<=clockCount+1;
        
        if(clockCount>=2) begin

            case(op) 
                8: begin

                    if(rt==0) begin
                        $write("%c", ext[7:0]);
                    end

                    


                end

                default: begin
                    halt <= 1;
                end


            endcase


        end
        pc<=pc+2;
        
        
    end


endmodule
