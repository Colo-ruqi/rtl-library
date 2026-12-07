`ifndef _DDR3_PARAM_DEFINE_
   `define _DDR3_PARAM_DEFINE_
   //***************************************************************************
   // The following parameters refer to width of various ports
   //***************************************************************************
   parameter COL_WIDTH             = 10;
                                     // # of memory Column Address bits.
   parameter CS_WIDTH              = 1;
                                     // # of unique CS outputs to memory.
   parameter DM_WIDTH              = 2;
                                     // # of DM (data mask)
   parameter DQ_WIDTH              = 16;
                                     // # of DQ (data)
   parameter DQS_WIDTH             = 2;
   parameter DQS_CNT_WIDTH         = 1;
                                     // = ceil(log2(DQS_WIDTH))
   parameter DRAM_WIDTH            = 8;
                                     // # of DQ per DQS
   parameter ECC                   = "OFF";
   parameter RANKS                 = 1;
                                     // # of Ranks.
   parameter ODT_WIDTH             = 1;
                                     // # of ODT outputs to memory.
   parameter ROW_WIDTH             = 15;
                                     // # of memory Row Address bits.
   parameter ADDR_WIDTH            = 29;
                                     // # = RANK_WIDTH + BANK_WIDTH
                                     //     + ROW_WIDTH + COL_WIDTH;
                                     // Chip Select is always tied to low for
                                     // single rank devices
   //***************************************************************************
   // The following parameters are mode register settings
   //***************************************************************************
   parameter BURST_MODE            = "8";
                                     // DDR3 SDRAM:
                                     // Burst Length (Mode Register 0).
                                     // # = "8", "4", "OTF".
                                     // DDR2 SDRAM:
                                     // Burst Length (Mode Register).
                                     // # = "8", "4".
   parameter CA_MIRROR             = "OFF";
                                     // C/A mirror opt for DDR3 dual rank
   
   //***************************************************************************
   // The following parameters are multiplier and divisor factors for PLLE2.
   // Based on the selected design frequency these parameters vary.
   //***************************************************************************
   parameter CLKIN_PERIOD          = 2500;
                                     // Input Clock Period


   //***************************************************************************
   // Simulation parameters
   //***************************************************************************
   parameter SIM_BYPASS_INIT_CAL   = "FAST";
                                     // # = "SIM_INIT_CAL_FULL" -  Complete
                                     //              memory init &
                                     //              calibration sequence
                                     // # = "SKIP" - Not supported
                                     // # = "FAST" - Complete memory init & use
                                     //              abbreviated calib sequence

   //***************************************************************************
   // IODELAY and PHY related parameters
   //***************************************************************************
   parameter TCQ                   = 100;
   //***************************************************************************
   // IODELAY and PHY related parameters
   //***************************************************************************
   parameter RST_ACTIVE = "HIGH";
//   parameter RST_ACT_LOW           = 1;
                                     // =1 for active low reset,
                                     // =0 for active high.

   //***************************************************************************
   // Referece clock frequency parameters
   //***************************************************************************
   parameter REFCLK_FREQ           = 200.0;
                                     // IODELAYCTRL reference clock frequency
   //***************************************************************************
   // System clock frequency parameters
   //***************************************************************************
   parameter tCK                   = 2500;
                                     // memory tCK paramter.
                     // # = Clock Period in pS.
   parameter nCK_PER_CLK           = 4;
                                     // # of memory CKs per fabric CLK

   

   //***************************************************************************
   // Debug and Internal parameters
   //***************************************************************************
   parameter DEBUG_PORT            = "OFF";
                                     // # = "ON" Enable debug signals/controls.
                                     //   = "OFF" Disable debug signals/controls.
   //***************************************************************************
   // Debug and Internal parameters
   //***************************************************************************
   parameter DRAM_TYPE             = "DDR3";

//   //***************************************************************************
//   // Traffic Gen related parameters
//   //***************************************************************************
//   parameter SIMULATION            = "TRUE";
//   parameter PORT_MODE             = "BI_MODE";
//   parameter DATA_MODE             = 4'b0010;
//   parameter TST_MEM_INSTR_MODE    = "R_W_INSTR_MODE";
//   parameter EYE_TEST              = "FALSE";
//                                     // set EYE_TEST = "TRUE" to probe memory
//                                     // signals. Traffic Generator will only
//                                     // write to one single location and no
//                                     // read transactions will be generated.
//   parameter DATA_PATTERN          = "DGEN_ALL";
//                                      // For small devices, choose one only.
//                                      // For large device, choose "DGEN_ALL"
//                                      // "DGEN_HAMMER", "DGEN_WALKING1",
//                                      // "DGEN_WALKING0","DGEN_ADDR","
//                                      // "DGEN_NEIGHBOR","DGEN_PRBS","DGEN_ALL"
//   parameter CMD_PATTERN           = "CGEN_ALL";
//                                      // "CGEN_PRBS","CGEN_FIXED","CGEN_BRAM",
//                                      // "CGEN_SEQUENTIAL", "CGEN_ALL"
//   parameter BEGIN_ADDRESS         = 32'h00000000;
//   parameter END_ADDRESS           = 32'h00000fff;
//   parameter PRBS_EADDR_MASK_POS   = 32'hff000000;
    

  //**************************************************************************//
  // Local parameters Declarations
  //**************************************************************************//

//  parameter real TPROP_DQS          = 0.00;
  parameter  TPROP_DQS          = 0;
                                       // Delay for DQS signal during Write Operation
//  parameter real TPROP_DQS_RD       = 0.00;
  parameter  TPROP_DQS_RD       = 0;
                       // Delay for DQS signal during Read Operation
//  parameter real TPROP_PCB_CTRL     = 0.00;
  parameter  TPROP_PCB_CTRL     = 0;
                       // Delay for Address and Ctrl signals
//  parameter real TPROP_PCB_DATA     = 0.00;
  parameter TPROP_PCB_DATA     = 0;
                       // Delay for data signal during Write operation
//  parameter real TPROP_PCB_DATA_RD  = 0.00;
  parameter  TPROP_PCB_DATA_RD  = 0;
                       // Delay for data signal during Read operation

  parameter MEMORY_WIDTH            = 16;
  parameter NUM_COMP                = DQ_WIDTH/MEMORY_WIDTH;
  parameter ECC_TEST 		   	= "OFF" ;
  parameter ERR_INSERT = (ECC_TEST == "ON") ? "OFF" : ECC ;
  

  parameter real REFCLK_PERIOD = (1000000.0/(2*REFCLK_FREQ));
  parameter RESET_PERIOD = 200000; //in pSec  
  parameter real SYSCLK_PERIOD = tCK;
`endif // _DDR3_PARAM_DEFINE_
