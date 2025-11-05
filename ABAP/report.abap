&---------------------------------------------------------------------
*& Report Z_PO_RAY_2025
&---------------------------------------------------------------------
REPORT z_po_ray_2025.
TABLES: ztb_po_ray_2025.
"----------- Selection Screen -----------

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  PARAMETERS: p_ebeln TYPE ekko-ebeln OBLIGATORY,
              p_bukrs TYPE ekko-bukrs.
  SELECT-OPTIONS: s_bedat FOR ztb_po_ray_2025-bedat.
SELECTION-SCREEN END OF BLOCK b1.
INITIALIZATION.
  " pastikan nilai dari SPA/GPA diambil sebelum cek obligatory
  GET PARAMETER ID 'BES' FIELD p_ebeln.
"----------- Data for REUSE ALV ----------
TYPE-POOLS: slis.
DATA: gt_out    TYPE STANDARD TABLE OF ztb_po_ray_2025,
      gt_fcat   TYPE slis_t_fieldcat_alv,
      gs_fcat   TYPE slis_fieldcat_alv,
      gs_layout TYPE slis_layout_alv,
      gt_sort   TYPE slis_t_sortinfo_alv,
      gs_sort   TYPE slis_sortinfo_alv.

"----------- OO Wrapper -----------------
CLASS lcl_app DEFINITION.
  PUBLIC SECTION.
    METHODS run.
  PRIVATE SECTION.
    METHODS get_source_data.
    METHODS build_fieldcat.
    METHODS build_sort.
    METHODS display_alv.
*    METHODS conv_meins.
ENDCLASS.

CLASS lcl_app IMPLEMENTATION.

  METHOD run.
    me->get_source_data( ).

    IF gt_out IS INITIAL.
      MESSAGE 'Data kosong di ZTB_PO_RAY_2025 (tidak ambil dari tabel standar)' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
*    me->conv_meins( ).
    me->build_fieldcat( ).
    me->build_sort( ).
    me->display_alv( ).
  ENDMETHOD.

METHOD get_source_data.
  CLEAR gt_out.

  SELECT *
    FROM ztb_po_ray_2025
    WHERE ebeln = @p_ebeln
      AND ( @p_bukrs IS INITIAL OR bukrs = @p_bukrs )
      AND bedat IN @s_bedat
    ORDER BY ebeln, bukrs, ebelp
    INTO TABLE @gt_out.

  " -- Convert MEINS to external
  FIELD-SYMBOLS <ls> TYPE ztb_po_ray_2025.
  DATA lv_meins_ext TYPE msehi.

  LOOP AT gt_out ASSIGNING <ls>.
    IF <ls>-meins IS INITIAL.
      CONTINUE.
    ENDIF.

    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
      EXPORTING
        input    = <ls>-meins
        language = sy-langu
      IMPORTING
        output   = lv_meins_ext
      EXCEPTIONS
        unit_not_found = 1
        OTHERS         = 2.

    IF sy-subrc = 0 AND lv_meins_ext IS NOT INITIAL.
      <ls>-meins = lv_meins_ext.  "overwrite agar ALV tampil eksternal
    ENDIF.
  ENDLOOP.
ENDMETHOD.


  "=== Get data langsung dari ZTB_PO_RAY_2025 ===
*  METHOD get_source_data.
*    CLEAR gt_out.
*
*    SELECT *
*      FROM ztb_po_ray_2025
*      WHERE ebeln = @p_ebeln
*        AND ( @p_bukrs IS INITIAL OR bukrs = @p_bukrs )
*        AND  bedat IN @s_bedat
*      ORDER BY ebeln, bukrs, ebelp
*      INTO TABLE @gt_out.
*
*    IF sy-subrc <> 0.
*      MESSAGE 'Data kosong di ZTB_PO_RAY_2025' TYPE 'S'.
*    ENDIF.
*  ENDMETHOD.
    "=== Konversi MEINS ke external display (bahasa logon) ===
*  METHOD conv_meins.
*    FIELD-SYMBOLS <ls> TYPE ztb_po_ray_2025.
*
*    LOOP AT gt_out ASSIGNING <ls>.
*      IF <ls>-meins IS INITIAL.
*        CONTINUE.
*      ENDIF.
*
*      CALL FUNCTION 'CUNIT_OUTPUT'
*        EXPORTING
*          unit_in  = <ls>-meins
*          language = sy-langu
*        IMPORTING
*          unit_out = <ls>-meins   " overwrite dengan eksternal (misal 'PC', 'KG', dst.)
*        EXCEPTIONS
*          unit_not_found = 1
*          not_found      = 2
*          OTHERS         = 3.
*
*      " Jika unit tidak ditemukan, biarkan apa adanya (optional: bisa di-handle)
*      IF sy-subrc <> 0.
*        CONTINUE.
*      ENDIF.
*    ENDLOOP.
*  ENDMETHOD.



  METHOD build_fieldcat.
    REFRESH gt_fcat.
    CALL FUNCTION 'REUSE_ALV_FIELDCATALOG_MERGE'
      EXPORTING
        i_program_name     = sy-repid
        i_internal_tabname = 'GT_OUT'
        i_structure_name   = 'ZTB_PO_RAY_2025'
      CHANGING
        ct_fieldcat        = gt_fcat.

    LOOP AT gt_fcat INTO gs_fcat.
      CASE gs_fcat-fieldname.
        WHEN 'EBELN'. gs_fcat-seltext_m = 'PO Number'.  gs_fcat-hotspot   = 'X'.
        WHEN 'EBELP'. gs_fcat-seltext_m = 'Item'.
        WHEN 'BUKRS'. gs_fcat-seltext_m = 'Company Code'.
        WHEN 'LIFNR'. gs_fcat-seltext_m = 'Vendor'.
        WHEN 'NAME1'. gs_fcat-seltext_m = 'Vendor Name'.
        WHEN 'MATNR'. gs_fcat-seltext_L = 'Code Material'. gs_fcat-hotspot   = 'X'.
        WHEN 'MAKTX'. gs_fcat-seltext_m = 'Description'.
        WHEN 'WERKS'. gs_fcat-seltext_m = 'Plant'.
        WHEN 'LGORT'. gs_fcat-seltext_m = 'SLoc'.
        WHEN 'MEINS'. gs_fcat-seltext_m = 'UoM'.
        WHEN 'MENGE'. gs_fcat-seltext_m = 'Quantity'.
        WHEN 'NETWR'. gs_fcat-seltext_m = 'Net Value'.
        WHEN 'NTPR'.  gs_fcat-seltext_m = 'Net Price'.
        WHEN 'WAERS'. gs_fcat-seltext_m = 'Currency'.
        WHEN 'BEDAT'. gs_fcat-seltext_m = 'Document Date'.
        WHEN 'BSART'. gs_fcat-seltext_m = 'PO Type'.
        WHEN 'KUNNR'. gs_fcat-seltext_m = 'Customer'.
      ENDCASE.
      MODIFY gt_fcat FROM gs_fcat.
    ENDLOOP.

*    gs_layout-zebra             = 'X'.
    gs_layout-colwidth_optimize = 'X'.
  ENDMETHOD.

  METHOD build_sort.
    REFRESH gt_sort.

    CLEAR gs_sort.
    gs_sort-spos      = 1.
    gs_sort-fieldname = 'EBELN'.
    gs_sort-up        = 'X'.
    "gs_sort-subtot  = 'X'.
    APPEND gs_sort TO gt_sort.

    CLEAR gs_sort.
    gs_sort-spos      = 2.
    gs_sort-fieldname = 'BUKRS'.
    gs_sort-up        = 'X'.
    APPEND gs_sort TO gt_sort.

    CLEAR gs_sort.
    gs_sort-spos      = 3.
    gs_sort-fieldname = 'EBELP'.
    gs_sort-up        = 'X'.
    APPEND gs_sort TO gt_sort.
  ENDMETHOD.

  METHOD display_alv.
    CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
      EXPORTING
        i_callback_program      = sy-repid
        i_callback_user_command = 'ALV_UCOMM'
        i_callback_top_of_page  = 'ALV_TOP'
        is_layout               = gs_layout
        it_fieldcat             = gt_fcat
        it_sort                 = gt_sort
        i_save                  = 'A'
      TABLES
        t_outtab                = gt_out
      EXCEPTIONS
        program_error           = 1
        OTHERS                  = 2.
    IF sy-subrc <> 0.
      MESSAGE 'Terjadi error saat menampilkan ALV' TYPE 'E'.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

"--- Header: Report Date & Selected Data (TOP-OF-PAGE)
FORM alv_top.
  DATA: lt_head TYPE slis_t_listheader,
        ls_head TYPE slis_listheader,
        lv_date TYPE char10,
        lv_cnt  TYPE i,
        lv_y    TYPE char4,
        lv_m    TYPE char2,
        lv_d    TYPE char2.

  "Format tanggal: DD.MM.YYYY (tanpa template string)
  lv_y = sy-datum(4).
  lv_m = sy-datum+4(2).
  lv_d = sy-datum+6(2).
  CONCATENATE lv_d lv_m lv_y INTO lv_date SEPARATED BY '.'.

  DESCRIBE TABLE gt_out LINES lv_cnt.

  CLEAR ls_head.
  ls_head-typ  = 'S'.
  ls_head-info = |Report Date : { lv_date }|.
  APPEND ls_head TO lt_head.

  CLEAR ls_head.
  ls_head-typ  = 'S'.
  ls_head-info = |Selected Data : { lv_cnt }|.
  APPEND ls_head TO lt_head.

  CALL FUNCTION 'REUSE_ALV_COMMENTARY_WRITE'
    EXPORTING
      it_list_commentary = lt_head.
ENDFORM.


*FORM alv_ucomm USING p_ucomm TYPE sy-ucomm
*                     ps_selfield TYPE slis_selfield.
*  DATA: ls_row   TYPE ztb_po_ray_2025,
*        lv_ebeln TYPE ekko-ebeln.
*
*  IF p_ucomm = '&IC1'.  " Double-click event
*    READ TABLE gt_out INTO ls_row INDEX ps_selfield-tabindex.
*    IF sy-subrc = 0 AND ls_row-ebeln IS NOT INITIAL.
*      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
*        EXPORTING
*          input  = ls_row-ebeln
*        IMPORTING
*          output = lv_ebeln.
*
*      CASE ps_selfield-fieldname.
*        WHEN 'EBELN'.
*          SET PARAMETER ID 'BES' FIELD lv_ebeln.
*          CALL TRANSACTION 'ME23N' AND SKIP FIRST SCREEN.
*        WHEN 'MATNR'.
*          SET PARAMETER ID 'BES' FIELD lv_ebeln.
*          CALL TRANSACTION 'Z_PO_RAY_2025' AND SKIP FIRST SCREEN.
*      ENDCASE.
*    ENDIF.
*  ENDIF.
*ENDFORM.
FORM alv_ucomm USING    p_ucomm     TYPE sy-ucomm
                        ps_selfield TYPE slis_selfield.
  DATA: ls_row     TYPE ztb_po_ray_2025,
        lv_ebeln_i TYPE ekko-ebeln.

  " --- Double-click EBELN -> ME23N (sudah OK) ---
  IF p_ucomm = '&IC1' AND ps_selfield-fieldname = 'EBELN'.
    READ TABLE gt_out INTO ls_row INDEX ps_selfield-tabindex.
    IF sy-subrc = 0 AND ls_row-ebeln IS NOT INITIAL.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING  input  = ls_row-ebeln
        IMPORTING  output = lv_ebeln_i.
      SET PARAMETER ID 'BES' FIELD lv_ebeln_i.
      CALL TRANSACTION 'ME23N' AND SKIP FIRST SCREEN.
    ENDIF.
    RETURN.
  ENDIF.

  " --- Double-click MATNR -> Z_PO_RAY_2025 (via TCODE, skip selection) ---
IF p_ucomm = '&IC1' AND ps_selfield-fieldname = 'MATNR'.
  READ TABLE gt_out INTO ls_row INDEX ps_selfield-tabindex.
  IF sy-subrc = 0 AND ls_row-ebeln IS NOT INITIAL.
    " pastikan format internal (nol depan)
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING  input  = ls_row-ebeln
      IMPORTING  output = lv_ebeln_i.

    " isi SPA/GPA utk PO
    SET PARAMETER ID 'BES' FIELD lv_ebeln_i.

    " panggil TRANSACTION (bukan SUBMIT)
    CALL TRANSACTION 'Z_PO_RAY_2025' AND SKIP FIRST SCREEN.
  ENDIF.
  RETURN.
ENDIF.
ENDFORM.



START-OF-SELECTION.
  DATA(lo_app) = NEW lcl_app( ).
  lo_app->run( ).