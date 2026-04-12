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
    reg [15:0]pc=0;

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


    wire sub=reg_rdata0-reg_rdata1;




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




    //pipeline registers
    reg[15:0] fetch_inst;
    wire[3:0] fetch_op=fetch_inst[15:12];
    wire[3:0] fetch_ra=fetch_inst[11:8];
    wire[3:0] fetch_rb=fetch_inst[7:4];
    wire[3:0] fetch_rt=fetch_inst[3:0];
    reg fetch_valid=0;
    reg[15:0] fetch_pc;




    reg[15:0] decode_inst;

    wire[3:0] decode_op=decode_inst[15:12];
    wire[3:0] decode_ra=decode_inst[11:8];
    wire[3:0] decode_rb=decode_inst[7:4];
    wire[3:0] decode_rt=decode_inst[3:0];
    reg decode_valid=0;
    reg[15:0] decode_pc;


    reg[15:0] reg_inst;
    wire[3:0] reg_op=reg_inst[15:12];
    wire[3:0] reg_ra=reg_inst[11:8];
    wire[3:0] reg_rb=reg_inst[7:4];
    wire[3:0] reg_rt=reg_inst[3:0];
    reg reg_valid=0;
    reg[15:0] reg_pc;


    reg[15:0] reg_result;
    reg[15:0] src0;
    reg[15:0] src1;


    reg [15:0] mem_inst;
    wire [3:0] mem_op=mem_inst[15:12];
    wire [3:0] mem_ra=mem_inst[11:8];
    wire [3:0] mem_rb=mem_inst[7:4];
    wire [3:0] mem_rt=mem_inst[3:0];

    reg mem_valid=0;
    reg [15:0] mem_pc;
    reg [15:0] mem_result;



    reg[15:0] wb_inst;
    wire[3:0] wb_op=wb_inst[15:12];
    wire[3:0] wb_ra=wb_inst[11:8];
    wire[3:0] wb_rb=wb_inst[7:4];
    wire[3:0] wb_rt=wb_inst[3:0];
    wire[7:0] imm=wb_inst[11:4];
    reg wb_valid=0;
    reg[15:0] wb_pc;
    reg[15:0] wb_result;



    



    reg[15:0] nextPC=2;



    reg branch_taken;
    reg[15:0] branch_target;
    reg illegal_inst;

    reg mem_writes_reg;
    reg wb_writes_reg;
    reg[3:0] mem_dest;
    reg[3:0] wb_dest;

    reg[15:0] fwd0;
    reg[15:0] fwd1;
    reg[15:0] wb_forward_data;


    always @(*) begin


        nextPC=pc + 2;
        reg_wen=0;
        reg_waddr=0;
        reg_wdata=0;
        reg_raddr0=0;
        reg_raddr1=0;
        mem_wen=0;
        mem_waddr=0;
        mem_wdata=0;
        mem_raddr1=0;
        reg_result=0;
        branch_taken=0;
        branch_target=pc+2;
        illegal_inst=0;
        src0=0;
        src1=0;

        mem_writes_reg=0;
        wb_writes_reg=0;
        mem_dest=0;
        wb_dest=0;
        fwd0=0;
        fwd1=0;
        wb_forward_data=0;

        //raw stuff
        if(mem_valid) begin
            if(mem_op==0 || mem_op==8 || mem_op==9) begin
                mem_writes_reg=1;
                mem_dest=mem_rt;
            end
        end

        if(wb_valid) begin
            if(wb_op==0 || wb_op==8 || wb_op==9 || (wb_op==15 && wb_rb==0)) begin
                wb_writes_reg=1;
                wb_dest=wb_rt;
                if(wb_op==15 && wb_rb==0) wb_forward_data=mem_rdata1;
                else wb_forward_data=wb_result;
            end
        end





        //decode
        if(decode_valid==1) begin
            reg_wen=0;
            mem_wen=0;

            
            case(decode_op) 

                8: begin
                    // reg_waddr=decode_rt;
                    //receive+decode
                end

                0: begin
                    //sub
                    // reg_waddr=decode_rt;
                    reg_raddr0=decode_ra;
                    reg_raddr1=decode_rb;
                end

                9: begin
                    //movh
                    // reg_waddr=decode_rt;
                    reg_raddr0=decode_rt;
                end

                14: begin

                    reg_raddr0=decode_ra;
                    reg_raddr1=decode_rt;

                end


                15: begin

                    reg_raddr0=decode_ra;
                    reg_raddr1=decode_rt;
                end


            endcase

        end


        if(reg_valid==1) begin
            //register values available
            case(reg_op) 
                
                0: begin
                    src0=(reg_ra==0) ? 0 : reg_rdata0;
                    src1=(reg_rb==0) ? 0 : reg_rdata1;
                    fwd0=src0;
                    fwd1=src1;
                    if(reg_ra!=0 && mem_writes_reg && mem_dest==reg_ra) fwd0=mem_result;
                    else if(reg_ra!=0 && wb_writes_reg && wb_dest==reg_ra) fwd0=wb_forward_data;
                    if(reg_rb!=0 && mem_writes_reg && mem_dest==reg_rb) fwd1=mem_result;
                    else if(reg_rb!=0 && wb_writes_reg && wb_dest==reg_rb) fwd1=wb_forward_data;
                    reg_result=fwd0-fwd1;
                end

                8: reg_result={{8{reg_inst[11]}}, reg_inst[11:4]};
                

                9: begin
                    src0=(reg_rt==0) ? 0 : reg_rdata0;
                    fwd0=src0;
                    if(reg_rt!=0 && mem_writes_reg && mem_dest==reg_rt) fwd0=mem_result;
                    else if(reg_rt!=0 && wb_writes_reg && wb_dest==reg_rt) fwd0=wb_forward_data;
                    reg_result = (fwd0 & 16'h00ff) | {reg_inst[11:4],8'h00};
                end

                

                14: begin
                    src0=(reg_ra==0) ? 0 : reg_rdata0;
                    src1=(reg_rt==0) ? 0 : reg_rdata1;
                    fwd0=src0;
                    fwd1=src1;
                    if(reg_ra!=0 && mem_writes_reg && mem_dest==reg_ra) fwd0=mem_result;
                    else if(reg_ra!=0 && wb_writes_reg && wb_dest==reg_ra) fwd0=wb_forward_data;
                    if(reg_rt!=0 && mem_writes_reg && mem_dest==reg_rt) fwd1=mem_result;
                    else if(reg_rt!=0 && wb_writes_reg && wb_dest==reg_rt) fwd1=wb_forward_data;
                    if(reg_rb==0 && fwd0==0) begin
                        branch_taken=1;
                        branch_target=fwd1;
                        nextPC=fwd1;
                    end
                    else if(reg_rb==1 && fwd0!=0) begin
                        branch_taken=1;
                        branch_target=fwd1;
                        nextPC=fwd1;
                    end
                    else if(reg_rb==2 && $signed(fwd0)<0) begin
                        branch_taken=1;
                        branch_target=fwd1;
                        nextPC=fwd1;
                    end
                    else if(reg_rb==3 && $signed(fwd0)>=0) begin
                        branch_taken=1;
                        branch_target=fwd1;
                        nextPC=fwd1;
                    end
                    else begin
                        nextPC=pc+2;
                        
                    end
                    
                     

                end


                
                15: begin
                    src0=(reg_ra==0) ? 0 : reg_rdata0;
                    src1=(reg_rt==0) ? 0 : reg_rdata1;
                    fwd0=src0;
                    fwd1=src1;
                    if(reg_ra!=0 && mem_writes_reg && mem_dest==reg_ra) fwd0=mem_result;
                    else if(reg_ra!=0 && wb_writes_reg && wb_dest==reg_ra) fwd0=wb_forward_data;
                    if(reg_rt!=0 && mem_writes_reg && mem_dest==reg_rt) fwd1=mem_result;
                    else if(reg_rt!=0 && wb_writes_reg && wb_dest==reg_rt) 
                        fwd1=wb_forward_data;


                    // else if(fe)
                    if(reg_rb==0) begin
                        
                        mem_raddr1=fwd0[15:1];
                    end

                    if(reg_rb==1) begin
                        mem_wen=1;
                        mem_wdata=fwd1;
                        mem_waddr=fwd0[15:1];
                    end



                end




            endcase


        end


        if(wb_valid==1) begin
            // reg_wen=1;
            case(wb_op)
                0: begin
                    reg_wen=1;
                    reg_waddr=wb_rt;
                    reg_wdata=wb_result;
                end

                8: begin

                    reg_wen=1;
                    reg_waddr=wb_rt;
                    reg_wdata=wb_result;


                end


                9: begin

                    reg_wen=1;
                    reg_waddr=wb_rt;
                    reg_wdata=wb_result;

                end

                14: begin
                    if(wb_rb>3) illegal_inst=1;
                end

                15: begin
                    if(wb_rb==0) begin
                        reg_wen=1;
                        reg_waddr=wb_rt;
                        reg_wdata=mem_rdata1;

                    end
                    else if(wb_rb==1) begin
                        //MONKEY
                    end
                    else if(wb_rb==2) begin
                        //MONKEY
                    end
                    else if(wb_rb==3) begin
                        //MONKEY
                    end
                    else illegal_inst=1;
                end

                default: illegal_inst=1;

            endcase

        end

        
    

    end


    //delay regs
    reg[15:0] fetch_d1=0;
    reg[15:0] fetch_d2=0;
    reg fetch_valid_d1=0;
    reg fetch_valid_d2=0;

    reg[15:0] clockCount=0;
    reg [15:0] isFetchValid;
    always @(posedge clk) begin
        if(branch_taken) begin
            pc<=branch_target;

            fetch_d1<=pc;
            fetch_valid_d1<=0;

            fetch_d2<=fetch_d1;
            fetch_valid_d2<=0;

            fetch_inst<=instruction;
            fetch_pc<=fetch_d2;
            fetch_valid<=0;

            decode_inst<=fetch_inst;
            decode_valid<=0;
            decode_pc<=fetch_pc;
        end
        else begin
            pc<=nextPC;

            fetch_d1<=pc;
            fetch_valid_d1<=1;

            fetch_d2<=fetch_d1;
            fetch_valid_d2<=fetch_valid_d1;

            fetch_inst<=instruction;
            fetch_pc<=fetch_d2;
            fetch_valid<=fetch_valid_d2;

            decode_inst<=fetch_inst;
            decode_valid<=fetch_valid;
            decode_pc<=fetch_pc;
        end

        reg_inst<=decode_inst;
        reg_valid<=decode_valid;
        reg_pc<=decode_pc;

        mem_inst<=reg_inst;
        mem_valid<=reg_valid;
        mem_pc<=reg_pc;
        mem_result<=reg_result;

        wb_inst<=mem_inst;
        wb_valid<=mem_valid;
        wb_pc<=mem_pc;
        wb_result<=mem_result;

        if (!halt && wb_valid && reg_wen && reg_waddr == 0) begin
            $write("%c", reg_wdata[7:0]);
        end

        if (wb_valid && illegal_inst) begin
            halt <= 1;
        end

        //fetch stage
       
        
        
    end


endmodule
