//-------------------------------------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_top.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [top] for [32 bit signed booth2 mul]
  //
//-------------------------------------------------------------------------------------------------------------
// stage 1 ( 1 clock ) : generate all product
// stage 2 ( 3 clock ) : binary tree compressor
// stage 3 ( 1 clock ) : 64 bit adder a + b = sum ( a and b is from binary tree compressor) 
// stage 4 ( 1 clock ) : 64 bit adder c + sum = dat_o ( c is the missing add one for highest pp)
//-------------------------------------------------------------------------------------------------------------
module booth2_mul_top (
  // global
  clk     ,
  rstn    ,
  // dat_i
  val_i   ,
  ai      ,
  bi      ,
  // dat_o
  val_o   ,
  dat_o
);

//*** PARAMETER ****************************************************************
  parameter    MUL_IN_WD             = -1                                      ;
  parameter    MUL_OUT_WD            = -1                                      ;
  localparam   BOOTH2_TRA_WD         = 3                                       ;
  localparam   PRODCUT_OUT_WD        = MUL_IN_WD + 1                           ;
  localparam   BOOTH2_TRA_NUM        = MUL_IN_WD / (BOOTH2_TRA_WD - 1)         ;
  localparam   AHEAD_ADD_WD          = MUL_OUT_WD                              ;
//*** INPUT/OUTPUT *************************************************************
  // global
  input                                                    clk  ;
  input                                                    rstn ;
  input                                                    val_i;
  // dat_i
  input  signed  [MUL_IN_WD                    - 1 : 0]    ai   ;
  input  signed  [MUL_IN_WD                    - 1 : 0]    bi   ;
  // dat_o
  output                                                   val_o;
  output signed  [MUL_OUT_WD                   - 1 : 0]    dat_o;
//*** WIRE/REG *****************************************************************
  // stage 1 GEAP ：Genrate All Product
  wire                                                    GEAP_val_i_w         ;
  wire       [MUL_IN_WD                       - 1 : 0]    GEAP_dat_a_i_w       ;
  wire       [MUL_IN_WD                       - 1 : 0]    GEAP_dat_b_i_w       ;
  wire                                                    GEAP_val_o_w         ;
  wire       [BOOTH2_TRA_NUM * PRODCUT_OUT_WD - 1 : 0]    GEAP_dat_pp_o_w      ;
  wire       [BOOTH2_TRA_NUM                  - 1 : 0]    GEAP_dat_s_o_w       ;
  wire       [BOOTH2_TRA_NUM                  - 1 : 0]    GEAP_dat_e_o_w       ;
  // stage 2 BTCA : Binary Tree Compressor Array
  wire                                                    BTCA_val_i_w         ;
  wire       [BOOTH2_TRA_NUM * PRODCUT_OUT_WD - 1 : 0]    BTCA_dat_pp_i_w      ;
  wire       [BOOTH2_TRA_NUM                  - 1 : 0]    BTCA_dat_s_i_w       ;
  wire       [BOOTH2_TRA_NUM                  - 1 : 0]    BTCA_dat_e_i_w       ;
  wire                                                    BTCA_val_o_w         ;
  wire       [MUL_OUT_WD                      - 1 : 0]    BTCA_dat_s_o_w       ;
  wire       [MUL_OUT_WD                      - 1 : 0]    BTCA_dat_c_o_w       ;
  // stage 3 ADDR : 64 bit Adder in stage 3
  wire                                                    ADD3_val_i_w         ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD3_dat_a_i_w       ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD3_dat_b_i_w       ;
  wire                                                    ADD3_val_o_w         ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD3_dat_sum_o_w     ;
  // stage 4 ADDR : 64 bit Adder in stage 4
  wire                                                    ADD4_val_i_w         ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD4_dat_a_i_w       ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD4_dat_b_i_w       ;
  wire                                                    ADD4_val_o_w         ;
  wire       [AHEAD_ADD_WD                    - 1 : 0]    ADD4_dat_sum_o_w     ;
  // pipline delay
  wire                                                    DLY_highest_pp_s_w   ;
  reg                                                     DLY_highest_pp_s_r0  ;
  reg                                                     DLY_highest_pp_s_r1  ;
  reg                                                     DLY_highest_pp_s_r2  ;
  reg                                                     DLY_highest_pp_s_r3  ;


  // genvar
  genvar                                                  gvIdx                ;
//*** MAIN BODY ****************************************************************
  // output
  assign val_o = ADD4_val_o_w     ;
  assign dat_o = ADD4_dat_sum_o_w ;

  // pipline delay
  assign DLY_highest_pp_s_w = GEAP_dat_s_o_w[BOOTH2_TRA_NUM - 1] ;
  always @ ( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      DLY_highest_pp_s_r0 <= 1'b0 ;
      DLY_highest_pp_s_r1 <= 1'b0 ;
      DLY_highest_pp_s_r2 <= 1'b0 ;
      DLY_highest_pp_s_r3 <= 1'b0 ;
    end
    else begin
      if( BTCA_val_i_w ) begin
        DLY_highest_pp_s_r0 <= DLY_highest_pp_s_w  ;     
      end
      DLY_highest_pp_s_r1 <= DLY_highest_pp_s_r0   ;
      DLY_highest_pp_s_r2 <= DLY_highest_pp_s_r1   ;
      if( ADD3_val_i_w ) begin
        DLY_highest_pp_s_r3 <= DLY_highest_pp_s_r2 ;
      end
    end
  end

  // stage 1 GEAP ：Genrate All Product
  assign GEAP_val_i_w   = val_i ;
  assign GEAP_dat_a_i_w = ai    ;
  assign GEAP_dat_b_i_w = bi    ;
  booth2_mul_all_pp_generator #(
    .MUL_IN_WD ( MUL_IN_WD )
  ) booth2_mul_all_pp_generator(
    .clk    ( clk             ) ,
    .rstn   ( rstn            ) ,
    .val_i  ( GEAP_val_i_w    ) ,
    .ai     ( GEAP_dat_a_i_w  ) ,
    .bi     ( GEAP_dat_b_i_w  ) ,
    .val_o  ( GEAP_val_o_w    ) ,
    .ppo    ( GEAP_dat_pp_o_w ) ,
    .so     ( GEAP_dat_s_o_w  ) ,
    .eo     ( GEAP_dat_e_o_w  )
  );
  // stage 2 BTCA : Binary Tree Compressor Array
  assign BTCA_val_i_w    = GEAP_val_o_w    ;
  assign BTCA_dat_pp_i_w = GEAP_dat_pp_o_w ;
  assign BTCA_dat_s_i_w  = GEAP_dat_s_o_w  ;
  assign BTCA_dat_e_i_w  = GEAP_dat_e_o_w  ;
  booth2_mul_binary_tree_compressor_array #(
    .MUL_IN_WD  ( MUL_IN_WD  )  ,
    .MUL_OUT_WD ( MUL_OUT_WD )
  ) booth2_mul_binary_tree_compressor_array(
    .clk    ( clk             ) ,
    .rstn   ( rstn            ) ,
    .val_i  ( BTCA_val_i_w    ) ,
    .ppi    ( BTCA_dat_pp_i_w ) ,
    .si     ( BTCA_dat_s_i_w  ) ,
    .ei     ( BTCA_dat_e_i_w  ) ,
    .val_o  ( BTCA_val_o_w    ) ,
    .so     ( BTCA_dat_s_o_w  ) ,
    .co     ( BTCA_dat_c_o_w  )
  );

  // stage 3 ADD3 : 64 bit carry look ahead adder in stage 3
  assign ADD3_val_i_w       = BTCA_val_o_w   ;
  assign ADD3_dat_a_i_w     = BTCA_dat_s_o_w ;
  assign ADD3_dat_b_i_w     = { BTCA_dat_c_o_w[AHEAD_ADD_WD - 2 : 0] , 1'b0 } ;
  booth2_mul_ahead_adder #(
    .DATA_THR( AHEAD_ADD_WD      )
  ) booth2_mul_64bit_ahead_adder_s3(
    .clk    ( clk                ) ,
    .rstn   ( rstn               ) ,
    .val_i  ( ADD3_val_i_w       ) ,
    .ai     ( ADD3_dat_a_i_w     ) ,
    .bi     ( ADD3_dat_b_i_w     ) ,
    .cin    ( 1'b0 ) ,
    .val_o  ( ADD3_val_o_w       ) ,
    .cout   ( /* unused */       ) ,
    .so     ( ADD3_dat_sum_o_w   )
  ) ;

  // stage 4 ADD4 : 64 bit carry look ahead adder in stage 4
  assign ADD4_val_i_w       = ADD3_val_o_w                        ;
  assign ADD4_dat_a_i_w     = ADD3_dat_sum_o_w                    ;
  assign ADD4_dat_b_i_w     = {33'b0, DLY_highest_pp_s_r3, 30'b0} ;
  booth2_mul_ahead_adder #(
    .DATA_THR( AHEAD_ADD_WD      )
  ) booth2_mul_64bit_ahead_adder_s4(
    .clk    ( clk                ) ,
    .rstn   ( rstn               ) ,
    .val_i  ( ADD4_val_i_w       ) ,
    .ai     ( ADD4_dat_a_i_w     ) ,
    .bi     ( ADD4_dat_b_i_w     ) ,
    .cin    ( 1'b0               ) ,
    .val_o  ( ADD4_val_o_w       ) ,
    .cout   ( /* unused */       ) ,
    .so     ( ADD4_dat_sum_o_w   )
  ) ;

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_3to2adder.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [do one bit full adder]
  //
//------------------------------------------------------------------------------

module booth2_mul_3to2adder (
  // dat_i
  ai      ,
  bi      ,
  cin     ,
  // dat_o
  cout    ,
  so
);

//*** PARAMETER ****************************************************************
  // NULL
//*** INPUT/OUTPUT *************************************************************
  // dat_i
  input    ai    ;
  input    bi    ;
  input    cin   ;
  // dat_o
  output   cout  ;
  output   so    ;
//*** WIRE/REG *****************************************************************
  wire     xor1_o_w ;
  wire     xor2_o_w ;
  wire     and1_o_w ;
  wire     and2_o_w ;
  wire     or1_o_w  ; 
//*** MaiN BODY ****************************************************************
  // output
  assign so   = xor2_o_w ;
  assign cout = or1_o_w  ;

  // main 
  assign or1_o_w  = and1_o_w | and2_o_w ;
  assign and1_o_w = xor1_o_w & cin ;
  assign and2_o_w = ~xor1_o_w & ai ;
  assign xor2_o_w = xor1_o_w ^ cin ;
  assign xor1_o_w = ai ^ bi ;

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_4bit_ahead_adder.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [do 4 bit carry look ahead adder]
  //
//------------------------------------------------------------------------------

module booth2_mul_4bit_ahead_adder (
  // dat_i
  ai      ,
  bi      ,
  cin     ,
  // dat_o
  cout    ,
  so
);

//*** PARAMETER ****************************************************************
  localparam DATA_THR = 4 ;
//*** INPUT/OUTPUT *************************************************************
  // dat_i
  input    [DATA_THR    - 1 : 0]    ai    ;
  input    [DATA_THR    - 1 : 0]    bi    ;
  input                             cin   ;
  // dat_o
  output                            cout  ;
  output   [DATA_THR    - 1 : 0]    so    ;
//*** WIRE/REG *****************************************************************
  wire     [DATA_THR    - 1 : 0]    c_w   ;
  wire     [DATA_THR    - 1 : 0]    p_w   ;
  wire     [DATA_THR    - 1 : 0]    g_w   ;

  // genvar
  genvar                            gvIdx ;
//*** MaiN BODY ****************************************************************
  // output
  assign cout  = c_w[DATA_THR - 1]      ;
  assign so[0] = ai[0] ^ bi[0] ^ cin    ;
  assign so[1] = ai[1] ^ bi[1] ^ c_w[0] ;
  assign so[2] = ai[2] ^ bi[2] ^ c_w[1] ;
  assign so[3] = ai[3] ^ bi[3] ^ c_w[2] ;


  // main
    assign c_w[0] = g_w[0]
                  | ( cin & p_w[0] )                            ;
    assign c_w[1] = g_w[1]
                  | ( g_w[0] & p_w[1] )
                  | ( cin & p_w[0] & p_w[1] )                   ;
    assign c_w[2] = g_w[2]
                  | ( g_w[1] & p_w[2] )
                  | ( g_w[0] & p_w[1] * p_w[2] )
                  | ( cin & p_w[0] & p_w[1] & p_w[2] )          ;
    assign c_w[3] = g_w[3]
                  | ( g_w[2] & p_w[3] )
                  | ( g_w[1] & p_w[2] & p_w[3] )
                  | ( g_w[0] & p_w[1] & p_w[2] & p_w[3] )
                  | ( cin & p_w[0] & p_w[1] & p_w[2] & p_w[3] ) ;
  generate
    for( gvIdx = 'd0 ;gvIdx < DATA_THR ;gvIdx = gvIdx + 'd1 ) begin : datAdderbit
      assign p_w[gvIdx] = ai[gvIdx] | bi[gvIdx] ;
      assign g_w[gvIdx] = ai[gvIdx] & bi[gvIdx] ;
    end
  endgenerate

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_4to2compressor.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [do 4-2 compressor]
  //
//------------------------------------------------------------------------------

module booth2_mul_4to2compressor (
  // dat_i
  ai      ,
  bi      ,
  ci      ,
  di      ,
  cin     ,
  // dat_o
  cout    ,
  so      ,
  co
);

//*** PARAMETER ****************************************************************
  // NULL
//*** INPUT/OUTPUT *************************************************************
  // dat_i
  input    ai    ;
  input    bi    ;
  input    ci    ;
  input    di    ;
  input    cin   ;
  // dat_o
  output   cout  ; // Carry out of the second 3to2adder
  output   so    ;
  output   co    ; // Carry out of the first  3to2adder
//*** WIRE/REG *****************************************************************
  wire     first_adder_so_w  ;
  wire     first_adder_co_w  ;
  wire     second_adder_so_w ;
  wire     second_adder_co_w ;
//*** MAIN BODY ****************************************************************
  // output
  assign cout = second_adder_co_w  ;
  assign so   = second_adder_so_w  ;
  assign co   = first_adder_co_w   ;  

  // main 
  booth2_mul_3to2adder firstadder(
    .ai      ( ai               ) ,
    .bi      ( bi               ) ,
    .cin     ( ci               ) ,
    .cout    ( first_adder_co_w ) ,
    .so      ( first_adder_so_w )
  ) ;

  booth2_mul_3to2adder secondadder(
    .ai      ( di                ) ,
    .bi      ( first_adder_so_w  ) ,
    .cin     ( cin               ) ,
    .cout    ( second_adder_co_w ) ,
    .so      ( second_adder_so_w )
  ) ;

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_ahead_adder.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [do DATA_THR bit adder based on 4 bit adder]
  //
//------------------------------------------------------------------------------

module booth2_mul_ahead_adder (
  // global
  clk     ,
  rstn    ,
  // dat_i
  val_i   ,
  ai      ,
  bi      ,
  cin     ,
  // dat_o
  val_o   ,
  cout    ,
  so
);

//*** PARAMETER ****************************************************************
  parameter  DATA_THR       = -1 ;
  localparam BASIC_ADDER_WD = 4  ;
//*** INPUT/OUTPUT *************************************************************
  // global
  input                                              clk   ;
  input                                              rstn  ;
  input                                              val_i ;
  // dat_i
  input       [DATA_THR                  - 1 : 0]    ai    ;
  input       [DATA_THR                  - 1 : 0]    bi    ;
  input                                              cin   ;
  // dat_o
  output  reg                                        val_o ;
  output  reg                                        cout  ;
  output  reg [DATA_THR                  - 1 : 0]    so    ;
//*** WIRE/REG *****************************************************************
  wire        [DATA_THR / BASIC_ADDER_WD - 1 : 0]    c_w   ;
  wire        [DATA_THR                  - 1 : 0]    s_w   ;
  // genvar
  genvar                            gvIdx ;
//*** MAIN BODY ****************************************************************
  // output
  // val_o
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      val_o <= 1'b0 ;
    end
    else begin
      val_o <= val_i ;
    end
  end
  // cout
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      cout <= 1'b0 ;
    end
    else begin
      if( val_i ) begin
        cout <= c_w[DATA_THR / BASIC_ADDER_WD - 1] ;
      end
    end
  end
  // so
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      so <= 'd0 ;
    end
    else begin
      if( val_i ) begin
        so <= s_w ;
      end
    end
  end

  // main
  booth2_mul_4bit_ahead_adder adder0(
    .ai      (  ai[BASIC_ADDER_WD * 'd1 - 'd1 -: BASIC_ADDER_WD]  ) ,
    .bi      (  bi[BASIC_ADDER_WD * 'd1 - 'd1 -: BASIC_ADDER_WD]  ) ,
    .cin     (  1'b0                                              ) ,
    .cout    (  c_w[0]                                            ) ,
    .so      (  s_w[BASIC_ADDER_WD * 'd1 - 'd1 -: BASIC_ADDER_WD] ) 
  ) ;

  generate
    for( gvIdx = 'd2 ;gvIdx < DATA_THR / BASIC_ADDER_WD + 1;gvIdx = gvIdx + 'd1 ) begin : datAdderStage
      booth2_mul_4bit_ahead_adder adder(
        .ai      (  ai[BASIC_ADDER_WD * gvIdx - 'd1 -: BASIC_ADDER_WD]  ) ,
        .bi      (  bi[BASIC_ADDER_WD * gvIdx - 'd1 -: BASIC_ADDER_WD]  ) ,
        .cin     (  c_w[gvIdx - 'd2]                                    ) ,
        .cout    (  c_w[gvIdx - 'd1]                                    ) ,
        .so      (  s_w[BASIC_ADDER_WD * gvIdx - 'd1 -: BASIC_ADDER_WD] ) 
      ) ;
    end
  endgenerate

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_all_pp_generator.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [generate all product]
  //
//------------------------------------------------------------------------------

module booth2_mul_all_pp_generator (
  // global
  clk     ,
  rstn    ,
  // dat_i
  val_i   ,
  ai      ,
  bi      ,
  // dat_o
  val_o   ,
  ppo     ,
  so      ,
  eo
);

//*** PARAMETER ****************************************************************
  parameter    MUL_IN_WD      = -1                              ;
  localparam   BOOTH2_TRA_WD  = 3                               ;
  localparam   PRODCUT_OUT_WD = MUL_IN_WD + 1                   ;
  localparam   BOOTH2_TRA_NUM = MUL_IN_WD / (BOOTH2_TRA_WD - 1) ;
//*** INPUT/OUTPUT *************************************************************
  // global
  input                                                    clk  ;
  input                                                    rstn ;
  input                                                    val_i;
  // dat_i
  input       [MUL_IN_WD                       - 1 : 0]    ai   ;
  input       [MUL_IN_WD                       - 1 : 0]    bi   ;
  // dat_o
  output  reg                                              val_o;
  output  reg [BOOTH2_TRA_NUM * PRODCUT_OUT_WD - 1 : 0]    ppo  ;
  output  reg [BOOTH2_TRA_NUM                  - 1 : 0]    so   ;
  output  reg [BOOTH2_TRA_NUM                  - 1 : 0]    eo   ;
//*** WIRE/REG *****************************************************************
  wire        [MUL_IN_WD                           : 0]    b_w  ;
  wire        [BOOTH2_TRA_NUM * PRODCUT_OUT_WD - 1 : 0]    pp_w ;
  wire        [BOOTH2_TRA_NUM                  - 1 : 0]    s_w  ;
  wire        [BOOTH2_TRA_NUM                  - 1 : 0]    e_w  ;
  // genvar
  genvar                                                   gvIdx;
//*** MAIN BODY ****************************************************************
  // output
  // val_o
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      val_o <= 1'b0 ;
    end
    else begin
      val_o <= val_i ;
    end
  end
  // ppo
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      ppo <= 'd0 ;
    end
    else begin
      if( val_i ) begin
        ppo <= pp_w ;
      end
    end
  end
  // so
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      so <= 'd0 ;
    end
    else begin
      if( val_i ) begin
        so <= s_w ;
      end
    end
  end
  // eo
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      eo <= 'd0 ;
    end
    else begin
      if( val_i ) begin
        eo <= e_w ;
      end
    end
  end

  // main
  generate
    for( gvIdx = 'd0 ;gvIdx < BOOTH2_TRA_NUM ;gvIdx = gvIdx + 'd1 ) begin : datPpGenStage
      booth2_mul_one_pp_generator #(
        .MUL_IN_WD ( MUL_IN_WD )
      ) one_pp_generator(
          .ai     ( ai ) ,
          .bi     ( b_w[ (gvIdx + 'd1) * (BOOTH2_TRA_WD - 'd1) -: BOOTH2_TRA_WD]  ) ,
          .ppo    ( pp_w[ (gvIdx + 'd1) * PRODCUT_OUT_WD - 'd1 -: PRODCUT_OUT_WD] ) ,
          .so     ( s_w[gvIdx]                                                    ) ,
          .eo     ( e_w[gvIdx]                                                    )
      ) ;
    end
  endgenerate
  
  assign b_w = {bi , 1'b0} ; 

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_binary_tree_compressor_array.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [do compress all products based on binary tree 4-2 compressor array]
  //
//------------------------------------------------------------------------------
// stage 1 : PP0 PP1 PP2 PP3 | PP4 PP5 PP6 PP7 | PP8 PP9 PP10 PP11 | PP12 PP13 PP14 PP15
// stage 2 :  SO0_s1  CO0_s1    SO1_s1  CO1_s1 |   SO2_s1  CO2_s1      SO3_s1   CO3_s1
// stage 3 :      SO0_s2            CO0_s2            SO1_s2               CO1_s2
// result  :                          SO0_s3         CO0_s3     
//------------------------------------------------------------------------------
module booth2_mul_binary_tree_compressor_array (
  // global
  clk     ,
  rstn    ,
  // dat_i
  val_i   ,
  ppi     ,
  si      ,
  ei      ,
  // dat_o
  val_o   ,
  so      ,
  co
);

//*** PARAMETER **********************************************************************************************************
  parameter    MUL_IN_WD             = -1                                                                                ;
  parameter    MUL_OUT_WD            = -1                                                                                ;
  localparam   BOOTH2_TRA_WD         = 3                                                                                 ;
  localparam   PRODCUT_OUT_WD        = MUL_IN_WD + 1                                                                     ;
  localparam   BOOTH2_TRA_NUM        = MUL_IN_WD / (BOOTH2_TRA_WD - 1)                                                   ;
  localparam   COM_IN_NUM            = 4                                                                                 ;
  localparam   PAD_SIGN_WD           = 2                                                                                 ;
  localparam   STAGE_1_PP0T3_IN_WD   = ( PRODCUT_OUT_WD ) + ( (COM_IN_NUM - 1) * (BOOTH2_TRA_WD - 1) ) + PAD_SIGN_WD     ;
  localparam   STAGE_1_PP4T7_IN_WD   = STAGE_1_PP0T3_IN_WD + BOOTH2_TRA_WD - 1                                           ;
  localparam   STAGE_1_PP8T11_IN_WD  = STAGE_1_PP4T7_IN_WD                                                               ;
  localparam   STAGE_1_PP12T15_IN_WD = STAGE_1_PP8T11_IN_WD - 1                                                          ;
  localparam   STAGE_2_SC0T1_IN_WD   = STAGE_1_PP0T3_IN_WD + 9                                                           ;
  localparam   STAGE_2_SC2T3_IN_WD   = STAGE_2_SC0T1_IN_WD                                                               ;
  localparam   STAGE_3_SC0T1_IN_WD   = MUL_OUT_WD                                                                        ;
//*** INPUT/OUTPUT *******************************************************************************************************
  // global
  input                                                    clk  ;
  input                                                    rstn ;
  input                                                    val_i;
  // dat_i
  input       [BOOTH2_TRA_NUM * PRODCUT_OUT_WD - 1 : 0]    ppi  ;
  input       [BOOTH2_TRA_NUM                  - 1 : 0]    si   ;
  input       [BOOTH2_TRA_NUM                  - 1 : 0]    ei   ;
  // dat_o
  output                                                   val_o;
  output      [MUL_OUT_WD                      - 1 : 0]    so   ;
  output      [MUL_OUT_WD                      - 1 : 0]    co   ;
//*** WIRE/REG *****************************************************************
  // stage 1
  wire                                                      STAGE_1_val_i_w    ;
  reg                                                       STAGE_1_val_o_r    ;
    // pp0 ~ pp3
  wire        [STAGE_1_PP0T3_IN_WD * COM_IN_NUM - 1 : 0]    STAGE_1_pp0_3_w    ;
  wire        [STAGE_1_PP0T3_IN_WD              - 1 : 0]    STAGE_1_so0_3_w    ;
  wire        [STAGE_1_PP0T3_IN_WD              - 1 : 0]    STAGE_1_co0_3_w    ;
  wire        [STAGE_1_PP0T3_IN_WD              - 1 : 0]    STAGE_1_ca0_3_w    ;
    // pp4 ~ pp7
  wire        [STAGE_1_PP4T7_IN_WD * COM_IN_NUM - 1 : 0]    STAGE_1_pp4_7_w    ;
  wire        [STAGE_1_PP4T7_IN_WD              - 1 : 0]    STAGE_1_so4_7_w    ;
  wire        [STAGE_1_PP4T7_IN_WD              - 1 : 0]    STAGE_1_co4_7_w    ;
  wire        [STAGE_1_PP4T7_IN_WD              - 1 : 0]    STAGE_1_ca4_7_w    ;
    // pp8 ~ pp11
  wire        [STAGE_1_PP8T11_IN_WD * COM_IN_NUM- 1 : 0]    STAGE_1_pp8_11_w   ;
  wire        [STAGE_1_PP8T11_IN_WD             - 1 : 0]    STAGE_1_so8_11_w   ;
  wire        [STAGE_1_PP8T11_IN_WD             - 1 : 0]    STAGE_1_co8_11_w   ;
  wire        [STAGE_1_PP8T11_IN_WD             - 1 : 0]    STAGE_1_ca8_11_w   ;
    // pp12 ~ pp15
  wire        [STAGE_1_PP12T15_IN_WD *COM_IN_NUM- 1 : 0]    STAGE_1_pp12_15_w  ;
  wire        [STAGE_1_PP12T15_IN_WD            - 1 : 0]    STAGE_1_so12_15_w  ;
  wire        [STAGE_1_PP12T15_IN_WD            - 1 : 0]    STAGE_1_co12_15_w  ;
  wire        [STAGE_1_PP12T15_IN_WD            - 1 : 0]    STAGE_1_ca12_15_w  ;
  // stage 2
  wire                                                      STAGE_2_val_i_w    ;
  reg                                                       STAGE_2_val_o_r    ;
    // so0 = so0_3 ; co0 = co0_3 ... 
    // sc means so & co
    // sc0 ~ sc1
  reg         [STAGE_2_SC0T1_IN_WD * COM_IN_NUM - 1 : 0]    STAGE_2_sc0_1_r    ;
  wire        [STAGE_2_SC0T1_IN_WD              - 1 : 0]    STAGE_2_so0_1_w    ;
  wire        [STAGE_2_SC0T1_IN_WD              - 1 : 0]    STAGE_2_co0_1_w    ;
  wire        [STAGE_2_SC0T1_IN_WD              - 1 : 0]    STAGE_2_ca0_1_w    ;
    // sc2 ~ sc3
  reg         [STAGE_2_SC2T3_IN_WD * COM_IN_NUM - 1 : 0]    STAGE_2_sc2_3_r    ;
  wire        [STAGE_2_SC2T3_IN_WD              - 1 : 0]    STAGE_2_so2_3_w    ;
  wire        [STAGE_2_SC2T3_IN_WD              - 1 : 0]    STAGE_2_co2_3_w    ;
  wire        [STAGE_2_SC2T3_IN_WD              - 1 : 0]    STAGE_2_ca2_3_w    ;
  // stage 3
  wire                                                      STAGE_3_val_i_w    ;
  reg                                                       STAGE_3_val_o_r    ;
    // sc0 ~ sc1
  reg         [STAGE_3_SC0T1_IN_WD * COM_IN_NUM - 1 : 0]    STAGE_3_sc0_1_r    ;
  wire        [STAGE_3_SC0T1_IN_WD              - 1 : 0]    STAGE_3_so0_1_w    ;
  reg         [STAGE_3_SC0T1_IN_WD              - 1 : 0]    STAGE_3_so0_1_r    ;
  wire        [STAGE_3_SC0T1_IN_WD              - 1 : 0]    STAGE_3_co0_1_w    ;
  reg         [STAGE_3_SC0T1_IN_WD              - 1 : 0]    STAGE_3_co0_1_r    ;
  wire        [STAGE_3_SC0T1_IN_WD              - 1 : 0]    STAGE_3_ca0_1_w    ;

  // genvar
  genvar                            gvIdx                                      ;
//*** MAIN BODY ****************************************************************
  // output
  // val_o
  assign val_o = STAGE_3_val_o_r ;
  assign so    = STAGE_3_so0_1_r ;
  assign co    = STAGE_3_co0_1_r ;

  // main
  // STAGE3
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_3_val_o_r <= 1'b0 ;
    end
    else begin
      STAGE_3_val_o_r <= STAGE_3_val_i_w ;
    end
  end

  assign STAGE_3_val_i_w = STAGE_2_val_o_r ;
  
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_3_so0_1_r <= 'd0 ;
      STAGE_3_co0_1_r <= 'd0 ;
    end
    else begin
      if( STAGE_3_val_i_w ) begin
        STAGE_3_so0_1_r <= STAGE_3_so0_1_w ;
        STAGE_3_co0_1_r <= STAGE_3_co0_1_w ;
      end
    end
  end

  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_3_sc0_1_r <= 'd0 ;
    end
    else begin
      if( STAGE_2_val_i_w ) begin
        STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd1 - 'd1 -: STAGE_3_SC0T1_IN_WD] <= { 14'b0, STAGE_2_so0_1_w }                              ;
        STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd2 - 'd1 -: STAGE_3_SC0T1_IN_WD] <= { 13'b0, STAGE_2_co0_1_w, 1'b0 }                        ;
        STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd3 - 'd1 -: STAGE_3_SC0T1_IN_WD] <= { STAGE_2_so2_3_w, 14'b0 }                              ;
        STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd4 - 'd1 -: STAGE_3_SC0T1_IN_WD] <= { STAGE_2_co2_3_w[STAGE_2_SC2T3_IN_WD - 2 : 0], 15'b0 } ;        
      end
    end
  end

  booth2_mul_4to2compressor stage3_compressor0(
    .ai    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             ) ,
    .cout  ( STAGE_3_co0_1_w[0]                               ) ,
    .so    ( STAGE_3_so0_1_w[0]                               ) ,
    .co    ( STAGE_3_ca0_1_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_3_SC0T1_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage3ComIdx
      booth2_mul_4to2compressor stage3_compressor(
        .ai    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_3_sc0_1_r[STAGE_3_SC0T1_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_3_ca0_1_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_3_co0_1_w[gvIdx]                             ) ,
        .so    ( STAGE_3_so0_1_w[gvIdx]                             ) ,
        .co    ( STAGE_3_ca0_1_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  // STAGE2
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_2_val_o_r <= 1'b0 ;
    end
    else begin
      STAGE_2_val_o_r <= STAGE_2_val_i_w ;
    end
  end

  assign STAGE_2_val_i_w = STAGE_1_val_o_r ;
  
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_2_sc0_1_r <= 'd0 ;
    end
    else begin
      if( STAGE_1_val_i_w ) begin
        STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd1 - 'd1 -: STAGE_2_SC0T1_IN_WD] <= { 9'b0, STAGE_1_so0_3_w }       ;
        STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd2 - 'd1 -: STAGE_2_SC0T1_IN_WD] <= { 8'b0, STAGE_1_co0_3_w, 1'b0 } ;
        STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd3 - 'd1 -: STAGE_2_SC0T1_IN_WD] <= { 1'b0, STAGE_1_so4_7_w, 6'b0 } ;
        STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd4 - 'd1 -: STAGE_2_SC0T1_IN_WD] <= { STAGE_1_co4_7_w, 7'b0 }       ;        
      end
    end
  end

  booth2_mul_4to2compressor stage2_compressor0(
    .ai    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             ) ,
    .cout  ( STAGE_2_co0_1_w[0]                               ) ,
    .so    ( STAGE_2_so0_1_w[0]                               ) ,
    .co    ( STAGE_2_ca0_1_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_2_SC0T1_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage2Com0T1Idx
      booth2_mul_4to2compressor stage2_compressor(
        .ai    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_2_sc0_1_r[STAGE_2_SC0T1_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_2_ca0_1_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_2_co0_1_w[gvIdx]                             ) ,
        .so    ( STAGE_2_so0_1_w[gvIdx]                             ) ,
        .co    ( STAGE_2_ca0_1_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_2_sc2_3_r <= 'd0 ;
    end
    else begin
      if( STAGE_1_val_i_w ) begin
        STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd1 - 'd1 -: STAGE_2_SC2T3_IN_WD] <= { 7'b0, STAGE_1_so8_11_w }                                 ;
        STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd2 - 'd1 -: STAGE_2_SC2T3_IN_WD] <= { 6'b0, STAGE_1_co8_11_w, 1'b0 }                           ;
        STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd3 - 'd1 -: STAGE_2_SC2T3_IN_WD] <= { STAGE_1_so12_15_w, 8'b0 }                                ;
        STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd4 - 'd1 -: STAGE_2_SC2T3_IN_WD] <= { STAGE_1_co12_15_w[STAGE_1_PP12T15_IN_WD - 2 : 0], 9'b0 } ;        
      end
    end
  end

  booth2_mul_4to2compressor stage2_compressor1(
    .ai    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             ) ,
    .cout  ( STAGE_2_co2_3_w[0]                               ) ,
    .so    ( STAGE_2_so2_3_w[0]                               ) ,
    .co    ( STAGE_2_ca2_3_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_2_SC2T3_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage2Com2T3Idx
      booth2_mul_4to2compressor stage2_compressor(
        .ai    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_2_sc2_3_r[STAGE_2_SC2T3_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_2_ca2_3_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_2_co2_3_w[gvIdx]                             ) ,
        .so    ( STAGE_2_so2_3_w[gvIdx]                             ) ,
        .co    ( STAGE_2_ca2_3_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  // STAGE1
  always @( posedge clk or negedge rstn ) begin
    if( !rstn ) begin
      STAGE_1_val_o_r <= 1'b0 ;
    end
    else begin
      STAGE_1_val_o_r <= STAGE_1_val_i_w ;
    end
  end

  assign STAGE_1_val_i_w = val_i ;

  assign STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd1 - 'd1 -: STAGE_1_PP0T3_IN_WD] = { 5'b0, ei[0], ~ei[0], ~ei[0], ppi[PRODCUT_OUT_WD * 'd1 - 'd1 -: PRODCUT_OUT_WD] }          ;
  assign STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd2 - 'd1 -: STAGE_1_PP0T3_IN_WD] = { 4'b0, 1'b1, ei[1], ppi[PRODCUT_OUT_WD * 'd2 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[0] }       ;
  assign STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd3 - 'd1 -: STAGE_1_PP0T3_IN_WD] = { 2'b0, 1'b1, ei[2], ppi[PRODCUT_OUT_WD * 'd3 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[1], 2'b0 } ;
  assign STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd4 - 'd1 -: STAGE_1_PP0T3_IN_WD] = { 1'b1, ei[3], ppi[PRODCUT_OUT_WD * 'd4 - 'd1 -: PRODCUT_OUT_WD],1'b0, si[2], 4'b0 }             ;        

  booth2_mul_4to2compressor stage1_compressor0(
    .ai    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             ) ,
    .cout  ( STAGE_1_co0_3_w[0]                               ) ,
    .so    ( STAGE_1_so0_3_w[0]                               ) ,
    .co    ( STAGE_1_ca0_3_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_1_PP0T3_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage1Com0T3Idx
      booth2_mul_4to2compressor stage1_compressor(
        .ai    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_1_pp0_3_w[STAGE_1_PP0T3_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_1_ca0_3_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_1_co0_3_w[gvIdx]                             ) ,
        .so    ( STAGE_1_so0_3_w[gvIdx]                             ) ,
        .co    ( STAGE_1_ca0_3_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  assign STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd1 - 'd1 -: STAGE_1_PP4T7_IN_WD] = { 6'b0, 1'b1, ei[4], ppi[PRODCUT_OUT_WD * 'd5 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[3] }          ;
  assign STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd2 - 'd1 -: STAGE_1_PP4T7_IN_WD] = { 4'b0, 1'b1, ei[5], ppi[PRODCUT_OUT_WD * 'd6 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[4], 2'b0 }    ;
  assign STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd3 - 'd1 -: STAGE_1_PP4T7_IN_WD] = { 2'b0, 1'b1, ei[6], ppi[PRODCUT_OUT_WD * 'd7 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[5], 4'b0 }    ;
  assign STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd4 - 'd1 -: STAGE_1_PP4T7_IN_WD] = { 1'b1, ei[7], ppi[PRODCUT_OUT_WD * 'd8 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[6], 6'b0 }          ;        

  booth2_mul_4to2compressor stage1_compressor1(
    .ai    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             ) ,
    .cout  ( STAGE_1_co4_7_w[0]                               ) ,
    .so    ( STAGE_1_so4_7_w[0]                               ) ,
    .co    ( STAGE_1_ca4_7_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_1_PP4T7_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage1Com4T7Idx
      booth2_mul_4to2compressor stage1_compressor(
        .ai    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_1_pp4_7_w[STAGE_1_PP4T7_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_1_ca4_7_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_1_co4_7_w[gvIdx]                             ) ,
        .so    ( STAGE_1_so4_7_w[gvIdx]                             ) ,
        .co    ( STAGE_1_ca4_7_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  assign STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd1 - 'd1 -: STAGE_1_PP8T11_IN_WD] = { 6'b0, 1'b1, ei[8], ppi[PRODCUT_OUT_WD * 'd9 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[7] }          ;
  assign STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd2 - 'd1 -: STAGE_1_PP8T11_IN_WD] = { 4'b0, 1'b1, ei[9], ppi[PRODCUT_OUT_WD * 'd10 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[8], 2'b0 }   ;
  assign STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd3 - 'd1 -: STAGE_1_PP8T11_IN_WD] = { 2'b0, 1'b1, ei[10], ppi[PRODCUT_OUT_WD * 'd11 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[9], 4'b0 }  ;
  assign STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd4 - 'd1 -: STAGE_1_PP8T11_IN_WD] = { 1'b1, ei[11], ppi[PRODCUT_OUT_WD * 'd12 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[10], 6'b0 }       ;        

  booth2_mul_4to2compressor stage1_compressor3(
    .ai    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                             )  ,
    .cout  ( STAGE_1_co8_11_w[0]                               ) ,
    .so    ( STAGE_1_so8_11_w[0]                               ) ,
    .co    ( STAGE_1_ca8_11_w[0]                               )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_1_PP8T11_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage18T11ComIdx
      booth2_mul_4to2compressor stage1_compressor(
        .ai    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_1_pp8_11_w[STAGE_1_PP8T11_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_1_ca8_11_w[gvIdx - 'd1]                       ) ,
        .cout  ( STAGE_1_co8_11_w[gvIdx]                             ) ,
        .so    ( STAGE_1_so8_11_w[gvIdx]                             ) ,
        .co    ( STAGE_1_ca8_11_w[gvIdx]                             )
      ) ;
    end
  endgenerate

  assign STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd1 - 'd1 -: STAGE_1_PP12T15_IN_WD] = { 5'b0, 1'b1, ei[12], ppi[PRODCUT_OUT_WD * 'd13 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[11] }        ;
  assign STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd2 - 'd1 -: STAGE_1_PP12T15_IN_WD] = { 3'b0, 1'b1, ei[13], ppi[PRODCUT_OUT_WD * 'd14 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[12], 2'b0 }  ;
  assign STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd3 - 'd1 -: STAGE_1_PP12T15_IN_WD] = { 1'b0, 1'b1, ei[14], ppi[PRODCUT_OUT_WD * 'd15 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[13], 4'b0 }  ;
  assign STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd4 - 'd1 -: STAGE_1_PP12T15_IN_WD] = { ei[15], ppi[PRODCUT_OUT_WD * 'd16 - 'd1 -: PRODCUT_OUT_WD], 1'b0, si[14], 6'b0 }              ;        

  booth2_mul_4to2compressor stage1_compressor2(
    .ai    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd0 + 'd0] ) ,
    .bi    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd1 + 'd0] ) ,
    .ci    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd2 + 'd0] ) ,
    .di    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd3 + 'd0] ) ,
    .cin   ( 1'b0                                                 ) ,
    .cout  ( STAGE_1_co12_15_w[0]                                 ) ,
    .so    ( STAGE_1_so12_15_w[0]                                 ) ,
    .co    ( STAGE_1_ca12_15_w[0]                                 )
  ) ;

  generate
    for( gvIdx = 'd1 ;gvIdx < STAGE_1_PP12T15_IN_WD ;gvIdx = gvIdx + 'd1 ) begin : datStage1Com12T15Idx
      booth2_mul_4to2compressor stage1_compressor(
        .ai    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd0 + gvIdx] ) ,
        .bi    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd1 + gvIdx] ) ,
        .ci    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd2 + gvIdx] ) ,
        .di    ( STAGE_1_pp12_15_w[STAGE_1_PP12T15_IN_WD * 'd3 + gvIdx] ) ,
        .cin   ( STAGE_1_ca12_15_w[gvIdx - 'd1]                         ) ,
        .cout  ( STAGE_1_co12_15_w[gvIdx]                               ) ,
        .so    ( STAGE_1_so12_15_w[gvIdx]                               ) ,
        .co    ( STAGE_1_ca12_15_w[gvIdx]                               )
      ) ;
    end
  endgenerate

//*** DEBUG ********************************************************************

  `ifdef DBUG
    // NULL
  `endif
endmodule
//------------------------------------------------------------------------------
  //
  //  Filename       : booth2_mul_one_pp_generator.v
  //  Author         : He Chenlong
  //  Status         : phase 000
  //  Reset          : 2022-12-4
  //  Description    : [logic] to [generate one product]
  //
//------------------------------------------------------------------------------

module booth2_mul_one_pp_generator (
  // dat_i
  ai      ,
  bi      ,
  // dat_o
  ppo     ,
  so      ,
  eo
);

//*** PARAMETER ****************************************************************
  // global
  parameter    MUL_IN_WD      = -1             ;
  localparam   BOOTH2_TRA_WD  = 3              ;
  localparam   PRODCUT_OUT_WD = MUL_IN_WD + 1  ;
//*** INPUT/OUTPUT *************************************************************
  // dat_i
  input    [MUL_IN_WD        - 1 : 0]    ai    ;
  input    [BOOTH2_TRA_WD    - 1 : 0]    bi    ;
  // dat_o
  output   [PRODCUT_OUT_WD   - 1 : 0]    ppo   ;
  output                                 so    ;
  output                                 eo    ;
//*** WIRE/REG *****************************************************************
  reg                                    e_w   ;
  reg      [PRODCUT_OUT_WD   - 1 : 0]    pp_w  ;
//*** MaiN BODY ****************************************************************
  // output
  assign so  = bi[BOOTH2_TRA_WD - 1] ;
  assign eo  = e_w  ;
  assign ppo = pp_w ;

  // main
  always @( * ) begin
    case( bi )
      'b000 : begin
        pp_w = 'd0 ;
        e_w  = 'd1 ;
      end
      'b001 , 'b010 : begin
        pp_w = {ai[MUL_IN_WD - 'd1] , ai} ;
        e_w  = ~ai[MUL_IN_WD - 'd1] ;
      end
      'b011 : begin
        pp_w = {ai , 1'b0} ;
        e_w  = ~ai[MUL_IN_WD - 'd1] ;
      end
      'b100 : begin
        pp_w = ~({ai , 1'b0}) ;
        e_w  = ai[MUL_IN_WD - 'd1] ;
      end
      'b101 , 'b110 : begin
        pp_w = ~({ai[MUL_IN_WD - 'd1] , ai}) ;
        e_w  = ai[MUL_IN_WD - 'd1] ;
      end
      'b111 : begin
        pp_w = {PRODCUT_OUT_WD{1'b1}} ;
        e_w  = 'd0 ;
      end
      default : begin
        pp_w = 'd0 ;
        e_w  = 'd1 ;
      end
    endcase
  end

//*** DEBUG ********************************************************************
  `ifdef DBUG
    // NULL
  `endif
endmodule
