"! Save-phase buffer: FOB values collected by action SaveFobDistribution are
"! written to ZETR_T_R102 in the saver (RAP transactional contract).
CLASS lcl_fob_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_fob,
             filen TYPE zetr_t_r102-filen,
             vbeln TYPE zetr_t_r102-vbeln,
             fob   TYPE zetr_t_r102-fob,
           END OF ty_fob,
           tt_fob TYPE STANDARD TABLE OF ty_fob WITH EMPTY KEY.

    CLASS-DATA mt_fob TYPE tt_fob.
ENDCLASS.

CLASS lcl_fob_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_zetr_ddl_i_bil_doc DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS releasetoaccountingbildoc FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_bil_doc~releasetoaccountingbildoc.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zetr_ddl_i_bil_doc RESULT result.


ENDCLASS.

CLASS lhc_zetr_ddl_i_bil_doc IMPLEMENTATION.

  METHOD releasetoaccountingbildoc.
  ENDMETHOD.

  METHOD get_instance_authorizations.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zetr_ddl_i_costing DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS releasetoaccountingbildoc FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_costing~releasetoaccountingbildoc.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zetr_ddl_i_costing RESULT result.

ENDCLASS.

CLASS lhc_zetr_ddl_i_costing IMPLEMENTATION.

  METHOD releasetoaccountingbildoc.
    " BDEF'te tanımlı; şu an işlevi yok (çağrıldığında hata vermemesi için boş)
  ENDMETHOD.

  METHOD get_instance_authorizations.
    " Yetki üst nesne (ZETR_DDL_I_EXP_HEAD) üzerinden kontrol edilir
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zetr_ddl_i_export_invh DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zetr_ddl_i_export_invh RESULT result.


    METHODS navigatednewpage FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_export_invh~navigatednewpage RESULT result.

    METHODS getpdf FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_export_invh~getpdf RESULT result.

    METHODS deletedinvoice FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_export_invh~deletedinvoice RESULT result.




ENDCLASS.

CLASS lhc_zetr_ddl_i_export_invh IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD navigatednewpage.
  ENDMETHOD.

  METHOD deletedinvoice.
    " BDEF'te tanımlı; şu an işlevi yok (çağrıldığında hata vermemesi için boş)
  ENDMETHOD.

  METHOD getpdf.
    LOOP AT keys INTO DATA(ls_key).
      DATA lv_button_id TYPE string.

      lv_button_id = ls_key-%param-buttonid.

      TRY.
          zbp_etr_ddl_i_prn_opr=>call_pdf( EXPORTING iv_button_id       = lv_button_id
                                                     iv_export_no       = ls_key-fileexportnumber
                                                     iv_billingdocument = ls_key-billingdocument
                                           IMPORTING ev_pdf             = DATA(lv_pdf)
                                                     ev_response_code   = DATA(lv_response_code)
                                                     ev_response_text   = DATA(lv_response_text) ).

          result = VALUE #( ( billingdocument  = ls_key-billingdocument
                              fileexportnumber = ls_key-fileexportnumber
                              %param-content   = lv_pdf  ) ) .

        CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
          APPEND VALUE #( %tky = ls_key-%tky
                          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                        text     = lx_dest->get_text( ) ) ) TO reported-zetr_ddl_i_export_invh.
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-zetr_ddl_i_export_invh.
      ENDTRY.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.

CLASS lsc_zetr_ddl_i_exp_head DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.
    METHODS save_modified  REDEFINITION .

    METHODS adjust_numbers REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_zetr_ddl_i_exp_head IMPLEMENTATION.


  METHOD adjust_numbers.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_fob_buffer=>mt_fob.
  ENDMETHOD.

  METHOD save_modified.

    DATA: lt_main        TYPE TABLE OF zetr_t_r101,
          ls_update_data TYPE zetr_t_r101,
          lt_exporttext  TYPE TABLE OF zetr_t_exp123,
          lt_dele        TYPE RANGE OF zetr_e_filen,
          lv_filen       TYPE zetr_e_filen.

    DATA: tb_struct TYPE REF TO cl_abap_structdescr,
          tb_comp   TYPE        abap_component_tab.

    FIELD-SYMBOLS: <fs_name>         TYPE any,
                   <fs_update_data>  TYPE any,
                   <fs_export_value> TYPE any.

    " FOB dağıtımı (action SaveFobDistribution) - DB yazımı save aşamasında
    LOOP AT lcl_fob_buffer=>mt_fob ASSIGNING FIELD-SYMBOL(<ls_fob>).
      UPDATE zetr_t_r102
         SET fob = @<ls_fob>-fob
       WHERE filen = @<ls_fob>-filen
         AND vbeln = @<ls_fob>-vbeln.
    ENDLOOP.
    CLEAR lcl_fob_buffer=>mt_fob.

    IF create-zetr_ddl_i_exp_head IS NOT INITIAL.

      SELECT * FROM zetr_ddl_c_txt_typ WITH PRIVILEGED ACCESS WHERE language = @sy-langu INTO TABLE @DATA(lt_texts).

      LOOP AT create-zetr_ddl_i_exp_head INTO DATA(ls_create).
        APPEND INITIAL LINE TO lt_main ASSIGNING FIELD-SYMBOL(<ls_main>).
        MOVE-CORRESPONDING ls_create TO <ls_main>.
        lv_filen = ls_create-filen.

        <ls_main>-erdat = cl_abap_context_info=>get_system_date( ).
        <ls_main>-erzet = cl_abap_context_info=>get_system_time( ).
        TRY.
            <ls_main>-ernam = cl_abap_context_info=>get_user_business_partner_id( ).
          CATCH cx_abap_context_info_error.
            " İş ortağı bulunamazsa teknik kullanıcı adı yazılır
            <ls_main>-ernam = cl_abap_context_info=>get_user_technical_name( ).
        ENDTRY.
      ENDLOOP.



      LOOP AT lt_texts ASSIGNING FIELD-SYMBOL(<fs_text>).
        APPEND INITIAL LINE TO lt_exporttext ASSIGNING FIELD-SYMBOL(<fs_exporttext>).
        <fs_exporttext>-filen      = lv_filen.
        <fs_exporttext>-objecttype = <fs_text>-textkey.
      ENDLOOP.

      IF lt_main IS NOT INITIAL.
        INSERT zetr_t_r101 FROM TABLE @lt_main.
      ENDIF.

      IF lt_exporttext IS NOT INITIAL.
        INSERT zetr_t_exp123 FROM TABLE @lt_exporttext.
      ENDIF.

      APPEND VALUE #( %key = VALUE #( filen = lv_filen )
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                    text     = |{ lv_filen } yaratılmıştır.| ) ) TO reported-zetr_ddl_i_exp_head.
    ENDIF.

    IF update-zetr_ddl_i_exp_head IS NOT INITIAL.
      DATA(ls_exp_header) = VALUE #( update-zetr_ddl_i_exp_head[ 1 ] OPTIONAL ).

      SELECT SINGLE * FROM zetr_t_r101 WHERE filen = @ls_exp_header-filen INTO @DATA(ls_r101) .

      LOOP AT update-zetr_ddl_i_exp_head INTO DATA(ls_update).
        tb_struct ?= cl_abap_typedescr=>describe_by_data( ls_update-%control ).

        LOOP AT tb_struct->components ASSIGNING FIELD-SYMBOL(<fs_components>).
          ASSIGN COMPONENT <fs_components>-name OF STRUCTURE ls_update-%control TO <fs_name>.

          IF <fs_name> = if_abap_behv=>mk-on.
            ASSIGN COMPONENT <fs_components>-name OF STRUCTURE ls_update TO <fs_update_data>.
            ASSIGN COMPONENT <fs_components>-name OF STRUCTURE ls_r101   TO <fs_export_value>.

*            IF <fs_components>-name = 'BANKID' AND <fs_update_data> IS INITIAL.
*              ls_r101-bankl = ''.
*              ls_r101-iban   = ''.
*            ENDIF.
            <fs_export_value> = <fs_update_data>.
          ENDIF.

        ENDLOOP.

      ENDLOOP.

      IF ls_r101 IS NOT INITIAL.


        IF ls_r101-iban IS INITIAL OR ls_r101-bankl IS INITIAL OR ls_r101-bankid IS INITIAL.
          ls_r101-bankl  = ''.
          ls_r101-iban   = ''.
          ls_r101-bankid = ''.
        ENDIF.

        ls_r101-aedat = cl_abap_context_info=>get_system_date( ).
        ls_r101-aezet = cl_abap_context_info=>get_system_time( ).
        TRY.
            ls_r101-aenam = cl_abap_context_info=>get_user_business_partner_id( ).
          CATCH cx_abap_context_info_error.
            " İş ortağı bulunamazsa teknik kullanıcı adı yazılır
            ls_r101-aenam = cl_abap_context_info=>get_user_technical_name( ).
        ENDTRY.

        MODIFY zetr_t_r101 FROM @ls_r101.
      ENDIF.

      APPEND VALUE #( %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                    text     = | { ls_r101-filen } numaralı dosya güncellenmiştir.| )
                                                    filen    = lv_filen  ) TO reported-zetr_ddl_i_exp_head.
    ENDIF.


    IF update-zetr_ddl_i_exp_txt IS NOT INITIAL.
      CLEAR lt_exporttext.

      LOOP AT update-zetr_ddl_i_exp_txt ASSIGNING FIELD-SYMBOL(<fs_txt>).
        APPEND INITIAL LINE TO lt_exporttext ASSIGNING FIELD-SYMBOL(<fs_export_new>).
        <fs_export_new>-text      = <fs_txt>-text.
        <fs_export_new>-filen     = <fs_txt>-filen.
        <fs_export_new>-objecttype = <fs_txt>-objecttype.
      ENDLOOP.


      MODIFY zetr_t_exp123 FROM TABLE @lt_exporttext.

    ENDIF.


    IF delete-zetr_ddl_i_exp_head IS NOT INITIAL.
      DATA(ls_exp_header_deleted) = VALUE #( delete-zetr_ddl_i_exp_head[ 1 ] OPTIONAL ).


      IF ls_exp_header_deleted-filen IS NOT INITIAL.
        UPDATE zetr_t_r101
           SET isdeleted = 'X'
         WHERE filen = @ls_exp_header_deleted-filen.
      ENDIF.

      APPEND VALUE #( %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                    text     = | { ls_exp_header_deleted-filen } numaralı dosya silinmiştir.| )
                                                    filen    = lv_filen ) TO reported-zetr_ddl_i_exp_head.


    ENDIF.

    IF delete-zetr_ddl_i_export_invh IS NOT INITIAL.
      DATA(ls_exp_invoice_deleted) = VALUE #( delete-zetr_ddl_i_export_invh[ 1 ] OPTIONAL ).

      DELETE FROM zetr_t_r102
            WHERE filen = @ls_exp_invoice_deleted-fileexportnumber
              AND vbeln = @ls_exp_invoice_deleted-billingdocument.

      DELETE FROM zetr_t_r103
            WHERE filen = @ls_exp_invoice_deleted-fileexportnumber
              AND vbeln = @ls_exp_invoice_deleted-billingdocument.



      APPEND VALUE #( %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                    text     = | { ls_exp_invoice_deleted-billingdocument } numaralı belge silinmiştir.| )
                                                    filen    = lv_filen ) TO reported-zetr_ddl_i_exp_head.

    ENDIF.

    IF delete-zetr_ddl_i_export_invi IS NOT INITIAL.
      DATA(ls_exp_invoice_item_deleted) = VALUE #( delete-zetr_ddl_i_export_invi[ 1 ] OPTIONAL ).

      SELECT SINGLE *
               FROM zetr_t_r103
              WHERE filen = @ls_exp_invoice_item_deleted-filen
                AND vbeln = @ls_exp_invoice_item_deleted-vbeln
                AND posnr <> @ls_exp_invoice_item_deleted-billingdocumentitem
               INTO @DATA(ls_other_item).

      IF ls_other_item IS INITIAL.
        DELETE FROM zetr_t_r102
              WHERE filen = @ls_exp_invoice_item_deleted-filen
                AND vbeln = @ls_exp_invoice_item_deleted-vbeln.

      ENDIF.
      DELETE FROM zetr_t_r103
            WHERE filen = @ls_exp_invoice_item_deleted-filen
              AND vbeln = @ls_exp_invoice_item_deleted-vbeln
              AND posnr = @ls_exp_invoice_item_deleted-billingdocumentitem.

      APPEND VALUE #( %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = | { ls_exp_invoice_item_deleted-vbeln } / { ls_exp_invoice_item_deleted-billingdocumentitem } numaralı belge silinmiştir.| )
                                                      filen    = lv_filen ) TO reported-zetr_ddl_i_exp_head.
    ENDIF.

  ENDMETHOD.


ENDCLASS.

CLASS lhc_zetr_ddl_i_exp_head DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zetr_ddl_i_exp_head RESULT result.
    METHODS releasetoaccounting FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_exp_head~releasetoaccounting.
    METHODS closedexport FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_exp_head~closedexport.
    METHODS savefobdistribution FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_i_exp_head~savefobdistribution.
    METHODS validategeneral FOR VALIDATE ON SAVE
      IMPORTING keys FOR zetr_ddl_i_exp_head~validategeneral.

    METHODS earlynumbering_create FOR NUMBERING
      IMPORTING entities FOR CREATE zetr_ddl_i_exp_head.

    METHODS precheck_create FOR PRECHECK
      IMPORTING entities FOR CREATE zetr_ddl_i_exp_head.
    METHODS precheck_update FOR PRECHECK
      IMPORTING entities FOR UPDATE zetr_ddl_i_exp_head.

    CONSTANTS: BEGIN OF cs_actvt,
                 create  TYPE c LENGTH 2 VALUE '01',
                 change  TYPE c LENGTH 2 VALUE '02',
                 delete  TYPE c LENGTH 2 VALUE '06',
                 release TYPE c LENGTH 2 VALUE '10',
               END OF cs_actvt.

    TYPES: BEGIN OF ty_auth_cache,
             bukrs TYPE zetr_ddl_i_exp_head-bukrs,
             actvt LIKE cs_actvt-change,
             auth  LIKE if_abap_behv=>auth-allowed,
           END OF ty_auth_cache.

    DATA mt_auth_cache TYPE SORTED TABLE OF ty_auth_cache WITH UNIQUE KEY bukrs actvt.

    METHODS check_company_code
      IMPORTING iv_bukrs       TYPE zetr_ddl_i_exp_head-bukrs
                iv_actvt       LIKE cs_actvt-change
      RETURNING VALUE(rv_auth) LIKE if_abap_behv=>auth-allowed.

ENDCLASS.

CLASS lhc_zetr_ddl_i_exp_head IMPLEMENTATION.



  METHOD earlynumbering_create.
    DATA(ls_mapped)   = mapped.
    DATA(ls_entities) = entities.
    DATA lv_filen   TYPE zetr_e_filen.
    DATA lv_nr_range_nr TYPE c LENGTH 2.

    IF ls_entities IS NOT INITIAL.

      SELECT *
        FROM zetr_ddl_i_doc_type
     FOR ALL ENTRIES IN @ls_entities
       WHERE exporttype = @ls_entities-expty
        INTO TABLE @DATA(lt_doc_type).
      IF lt_doc_type IS NOT INITIAL.
        lv_nr_range_nr = lt_doc_type[ 1 ]-numki.
      ELSE.
        lv_nr_range_nr = '10'.
      ENDIF.

    ENDIF.

    TRY.
        cl_numberrange_runtime=>number_get( EXPORTING nr_range_nr       = lv_nr_range_nr
                                                      object            = 'ZETR_EXP'
                                            IMPORTING number            = DATA(number_range_key)
                                                     returncode         = DATA(number_range_return_code)
                                                      returned_quantity = DATA(number_range_returned_quantity) ).

        lv_filen = |{ number_range_key ALPHA = OUT }|.

      CATCH cx_nr_object_not_found cx_number_ranges INTO DATA(lo_number).
        APPEND VALUE #( %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lo_number->get_text( ) ) ) TO reported-zetr_ddl_i_exp_head.
    ENDTRY.



    mapped-zetr_ddl_i_exp_head = VALUE #( ( %cid = entities[ 1 ]-%cid
                                           filen = lv_filen ) ).

  ENDMETHOD.
  METHOD get_instance_authorizations.
    READ ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      FIELDS ( bukrs )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_head)
      FAILED DATA(ls_read_failed).

    failed-zetr_ddl_i_exp_head = CORRESPONDING #( ls_read_failed-zetr_ddl_i_exp_head ).

    LOOP AT lt_head ASSIGNING FIELD-SYMBOL(<ls_head>).
      APPEND VALUE #( %tky = <ls_head>-%tky ) TO result ASSIGNING FIELD-SYMBOL(<ls_result>).

      IF requested_authorizations-%update = if_abap_behv=>mk-on.
        <ls_result>-%update = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                  iv_actvt = cs_actvt-change ).
      ENDIF.

      IF requested_authorizations-%delete = if_abap_behv=>mk-on.
        <ls_result>-%delete = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                  iv_actvt = cs_actvt-delete ).
      ENDIF.

      IF requested_authorizations-%action-releasetoaccounting = if_abap_behv=>mk-on.
        <ls_result>-%action-releasetoaccounting = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                                      iv_actvt = cs_actvt-release ).
      ENDIF.

      IF requested_authorizations-%assoc-_invoiceheader = if_abap_behv=>mk-on.
        <ls_result>-%assoc-_invoiceheader = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                                iv_actvt = cs_actvt-change ).
      ENDIF.

      IF requested_authorizations-%assoc-_invoiceitem = if_abap_behv=>mk-on.
        <ls_result>-%assoc-_invoiceitem = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                              iv_actvt = cs_actvt-change ).
      ENDIF.

      IF requested_authorizations-%assoc-_texts = if_abap_behv=>mk-on.
        <ls_result>-%assoc-_texts = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                        iv_actvt = cs_actvt-change ).
      ENDIF.

      IF requested_authorizations-%assoc-_billingdocument = if_abap_behv=>mk-on.
        <ls_result>-%assoc-_billingdocument = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                                  iv_actvt = cs_actvt-change ).
      ENDIF.

      IF requested_authorizations-%assoc-_costing = if_abap_behv=>mk-on.
        <ls_result>-%assoc-_costing = check_company_code( iv_bukrs = <ls_head>-bukrs
                                                          iv_actvt = cs_actvt-change ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD releasetoaccounting.
    READ ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      FIELDS ( isaccounting )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_head)
      FAILED DATA(ls_read_failed).

    failed-zetr_ddl_i_exp_head = CORRESPONDING #( ls_read_failed-zetr_ddl_i_exp_head ).
    IF lt_head IS INITIAL.
      RETURN.
    ENDIF.

    " DB yazımı save aşamasında (save_modified) yapılır
    MODIFY ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      UPDATE FIELDS ( isaccounting )
      WITH VALUE #( FOR ls_head IN lt_head
                    ( %tky         = ls_head-%tky
                      isaccounting = COND #( WHEN ls_head-isaccounting = abap_true
                                             THEN abap_false
                                             ELSE abap_true ) ) )
      FAILED DATA(ls_upd_failed).

    IF ls_upd_failed-zetr_ddl_i_exp_head IS NOT INITIAL.
      failed-zetr_ddl_i_exp_head = CORRESPONDING #( ls_upd_failed-zetr_ddl_i_exp_head ).
      RETURN.
    ENDIF.

    APPEND VALUE #( %msg = new_message( id       = 'ZETR_EXP'
                                        number   = '004'
                                        severity = if_abap_behv_message=>severity-success ) ) TO reported-zetr_ddl_i_exp_head.
  ENDMETHOD.

  METHOD closedexport.
    READ ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      FIELDS ( clsed )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_head)
      FAILED DATA(ls_read_failed).

    failed-zetr_ddl_i_exp_head = CORRESPONDING #( ls_read_failed-zetr_ddl_i_exp_head ).
    IF lt_head IS INITIAL.
      RETURN.
    ENDIF.

    " DB yazımı save aşamasında (save_modified) yapılır
    MODIFY ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      UPDATE FIELDS ( clsed )
      WITH VALUE #( FOR ls_head IN lt_head
                    ( %tky  = ls_head-%tky
                      clsed = COND #( WHEN ls_head-clsed = abap_true
                                      THEN abap_false
                                      ELSE abap_true ) ) )
      FAILED DATA(ls_upd_failed).

    IF ls_upd_failed-zetr_ddl_i_exp_head IS NOT INITIAL.
      failed-zetr_ddl_i_exp_head = CORRESPONDING #( ls_upd_failed-zetr_ddl_i_exp_head ).
      RETURN.
    ENDIF.

    APPEND VALUE #( %msg = new_message( id       = 'ZETR_EXP'
                                        number   = '006'
                                        severity = if_abap_behv_message=>severity-success ) ) TO reported-zetr_ddl_i_exp_head.
  ENDMETHOD.

  METHOD savefobdistribution.

    TYPES:
      BEGIN OF ty_fob_line,
        billing_document TYPE string,
        fob_amount       TYPE string,
      END OF ty_fob_line,

      BEGIN OF ty_fob_update,
        vbeln TYPE zetr_t_r102-vbeln,
        fob   TYPE zetr_t_r102-fob,
      END OF ty_fob_update,

      tt_fob_line   TYPE STANDARD TABLE OF ty_fob_line
        WITH EMPTY KEY,

      tt_fob_update TYPE STANDARD TABLE OF ty_fob_update
        WITH EMPTY KEY.

    DATA:
      lt_fob_json      TYPE tt_fob_line,
      lt_fob_update    TYPE tt_fob_update,
      lv_json          TYPE string,
      lv_total         TYPE decfloat34,
      lv_vbeln         TYPE zetr_t_r102-vbeln,
      lv_fob_val       TYPE zetr_t_r102-fob,
      lv_current_shpno TYPE zetr_t_r101-shpno,
      lv_current_total TYPE decfloat34,
      lv_shpno         TYPE zetr_e_shpno.

    READ TABLE keys
      INTO DATA(ls_key)
      INDEX 1.

    IF sy-subrc <> 0 OR ls_key IS INITIAL.
      RETURN.
    ENDIF.

    lv_json = ls_key-%param-fobdata.

    " JSON -> internal table
    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = lv_json
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = lt_fob_json
    ).

    " JSON boşsa hata
    IF lt_fob_json IS INITIAL.

      APPEND VALUE #(
        %tky = ls_key-%tky
        %msg = new_message(
          id       = 'ZETR_EXP'
          number   = '010'
          severity = if_abap_behv_message=>severity-error
        )
      ) TO reported-zetr_ddl_i_exp_head.

      APPEND VALUE #(
        %tky = ls_key-%tky
      ) TO failed-zetr_ddl_i_exp_head.

      RETURN.

    ENDIF.

    CLEAR:
      lv_total,
      lt_fob_update.

    " ─────────────────────────────────────────────────────────────
    " 1. Aşama: Verileri doğrula ve toplam FOB değerini hesapla
    " ─────────────────────────────────────────────────────────────
    LOOP AT lt_fob_json ASSIGNING FIELD-SYMBOL(<fs_fob>).

      CLEAR:
        lv_vbeln,
        lv_fob_val.

      " Fatura numarasını SAP internal formata çevir
      " 90000091 -> 0090000091
      lv_vbeln = |{
        <fs_fob>-billing_document
        ALPHA = IN
      }|.

      " FOB değerini decimal alana çevir
      TRY.

          lv_fob_val = CONV #(
            <fs_fob>-fob_amount
          ).

        CATCH cx_sy_conversion_no_number
              cx_sy_conversion_overflow.

          APPEND VALUE #(
            %tky = ls_key-%tky
            %msg = new_message_with_text(
              severity = if_abap_behv_message=>severity-error
              text     = |{
                <fs_fob>-billing_document
              } faturası için FOB değeri geçersiz.|
            )
          ) TO reported-zetr_ddl_i_exp_head.

          APPEND VALUE #(
            %tky = ls_key-%tky
          ) TO failed-zetr_ddl_i_exp_head.

          RETURN.

      ENDTRY.

      " Negatif değer kontrolü
      IF lv_fob_val < 0.

        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text     = |FOB değeri negatif olamaz: { lv_vbeln }|
          )
        ) TO reported-zetr_ddl_i_exp_head.

        APPEND VALUE #(
          %tky = ls_key-%tky
        ) TO failed-zetr_ddl_i_exp_head.

        RETURN.

      ENDIF.

      " Faturanın tabloda olup olmadığını güncellemeden kontrol et
      SELECT SINGLE @abap_true
        FROM zetr_t_r102
        WHERE filen = @ls_key-filen
          AND vbeln = @lv_vbeln
        INTO @DATA(lv_invoice_exists).

      IF sy-subrc <> 0.

        APPEND VALUE #(
          %tky = ls_key-%tky
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text     = |{
              lv_vbeln
            } numaralı fatura ZETR_T_R102 tablosunda bulunamadı.|
          )
        ) TO reported-zetr_ddl_i_exp_head.

        APPEND VALUE #(
          %tky = ls_key-%tky
        ) TO failed-zetr_ddl_i_exp_head.

        RETURN.

      ENDIF.

      APPEND VALUE #(
        vbeln = lv_vbeln
        fob   = lv_fob_val
      ) TO lt_fob_update.

      lv_total = lv_total + lv_fob_val.

    ENDLOOP.

    " ─────────────────────────────────────────────────────────────
    " 2. Aşama: R101 üzerindeki mevcut SHPNO değerini kontrol et
    " ─────────────────────────────────────────────────────────────
    SELECT SINGLE shpno
      FROM zetr_t_r101
      WHERE filen = @ls_key-filen
      INTO @lv_current_shpno.

    IF sy-subrc <> 0.

      APPEND VALUE #(
        %tky = ls_key-%tky
        %msg = new_message_with_text(
          severity = if_abap_behv_message=>severity-error
          text     = |{
            ls_key-filen
          } numaralı ihracat dosyası ZETR_T_R101 tablosunda bulunamadı.|
        )
      ) TO reported-zetr_ddl_i_exp_head.

      APPEND VALUE #(
        %tky = ls_key-%tky
      ) TO failed-zetr_ddl_i_exp_head.

      RETURN.

    ENDIF.

    lv_current_total = CONV decfloat34( lv_current_shpno ).

    " Mevcut SHPNO, girilen FOB toplamından büyükse işlemi durdur
    IF  lv_total > lv_current_total .

      APPEND VALUE #(
        %tky = ls_key-%tky
        %msg = new_message_with_text(
          severity = if_abap_behv_message=>severity-error
          text     = |Mevcut FOB$ değerinden büyük değer girilemez.|
        )
      ) TO reported-zetr_ddl_i_exp_head.

      APPEND VALUE #(
        %tky = ls_key-%tky
      ) TO failed-zetr_ddl_i_exp_head.

      RETURN.

    ENDIF.

    " ─────────────────────────────────────────────────────────────
    " 3. Aşama: R102 FOB değerleri save aşamasında yazılır (lcl_fob_buffer),
    "           toplam FOB R101-SHPNO alanına EML ile aktarılır
    " ─────────────────────────────────────────────────────────────
    DELETE lcl_fob_buffer=>mt_fob WHERE filen = ls_key-filen.
    LOOP AT lt_fob_update ASSIGNING FIELD-SYMBOL(<fs_update>).
      APPEND VALUE #( filen = ls_key-filen
                      vbeln = <fs_update>-vbeln
                      fob   = <fs_update>-fob ) TO lcl_fob_buffer=>mt_fob.
    ENDLOOP.

    lv_shpno = CONV zetr_e_shpno( lv_total ).

    MODIFY ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      UPDATE FIELDS ( shpno )
      WITH VALUE #( ( %tky  = ls_key-%tky
                      shpno = lv_shpno ) )
      FAILED DATA(ls_upd_failed).

    IF ls_upd_failed-zetr_ddl_i_exp_head IS NOT INITIAL.
      DELETE lcl_fob_buffer=>mt_fob WHERE filen = ls_key-filen.

      APPEND VALUE #(
        %tky = ls_key-%tky
        %msg = new_message_with_text(
          severity = if_abap_behv_message=>severity-error
          text     = |{
            ls_key-filen
          } numaralı ihracat dosyası güncellenemedi.|
        )
      ) TO reported-zetr_ddl_i_exp_head.

      APPEND VALUE #(
        %tky = ls_key-%tky
      ) TO failed-zetr_ddl_i_exp_head.

      RETURN.
    ENDIF.

    APPEND VALUE #(
      %tky = ls_key-%tky
      %msg = new_message(
        id       = 'ZETR_EXP'
        number   = '011'
        severity = if_abap_behv_message=>severity-success
      )
    ) TO reported-zetr_ddl_i_exp_head.

  ENDMETHOD.

  METHOD validategeneral.

    DATA lt_messages    TYPE zetr_tt_messages.
    DATA ls_method_data TYPE zetr_ddl_i_exp_head.

    READ ENTITIES OF zetr_ddl_i_exp_head IN LOCAL MODE
      ENTITY zetr_ddl_i_exp_head
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_data).

    DATA(lo_instance) = zetr_if_validation=>get_instance(  ).
    LOOP AT lt_data INTO DATA(ls_data).

      ls_method_data = CORRESPONDING #( ls_data ).

      CALL BADI lo_instance->check_validation_properties
        EXPORTING
          is_data  = ls_method_data
        IMPORTING
          messages = lt_messages.

    ENDLOOP.


    LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<fs_messages>).

      DATA ls_reported LIKE LINE OF reported-zetr_ddl_i_exp_head.
      DATA(lv_component) = |%element-{ <fs_messages>-field }|.

      FIELD-SYMBOLS <fs_element> TYPE any.

      ASSIGN COMPONENT lv_component
             OF STRUCTURE ls_reported
             TO <fs_element>.

      IF <fs_element> IS ASSIGNED.

        <fs_element> = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text     = <fs_messages>-message
        ).

      ELSE.
        " Fallback: alan bulunamazsa generic message ver
        ls_reported-%msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-information
            text     = <fs_messages>-message
        ).
      ENDIF.

      APPEND ls_reported TO reported-zetr_ddl_i_exp_head.

    ENDLOOP.


*    LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<fs_messages>).
*      DATA ls_reported TYPE zetr_ddl_i_exp_head.
*
*      FIELD-SYMBOLS:
*        <fs_element> TYPE any.
*
*      ASSIGN COMPONENT |%element-{ <fs_messages>-field }|
*             OF STRUCTURE ls_reported
*             TO <fs_element>.
*
*      IF sy-subrc = 0.
*        <fs_element> = new_message_with_text(
*            severity = if_abap_behv_message=>severity-error
*            text     = <fs_messages>-message
*        ).
*      ENDIF.
*
*
*
*      APPEND ls_reported TO  reported-zetr_ddl_i_exp_head.
*    ENDLOOP.

  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities ASSIGNING FIELD-SYMBOL(<ls_entity>).
      IF <ls_entity>-bukrs IS INITIAL.
        APPEND VALUE #( %cid        = <ls_entity>-%cid
                        %create     = if_abap_behv=>mk-on
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-zetr_ddl_i_exp_head.

        APPEND VALUE #( %cid            = <ls_entity>-%cid
                        %create         = if_abap_behv=>mk-on
                        %element-bukrs  = if_abap_behv=>mk-on
                        %msg            = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                                 text     = |Şirket kodu boş bırakılamaz| ) ) TO reported-zetr_ddl_i_exp_head.
        CONTINUE.
      ENDIF.

      IF check_company_code( iv_bukrs = <ls_entity>-bukrs
                             iv_actvt = cs_actvt-create ) = if_abap_behv=>auth-allowed.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %cid        = <ls_entity>-%cid
                      %create     = if_abap_behv=>mk-on
                      %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-zetr_ddl_i_exp_head.

      APPEND VALUE #( %cid            = <ls_entity>-%cid
                      %create         = if_abap_behv=>mk-on
                      %element-bukrs  = if_abap_behv=>mk-on
                      %msg            = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                               text     = |Şirket kodu { <ls_entity>-bukrs } için yetkiniz yok| ) ) TO reported-zetr_ddl_i_exp_head.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_update.
    LOOP AT entities ASSIGNING FIELD-SYMBOL(<ls_entity>) WHERE %control-bukrs = if_abap_behv=>mk-on.
      IF <ls_entity>-bukrs IS INITIAL.
        APPEND VALUE #( %tky        = <ls_entity>-%tky
                        %update     = if_abap_behv=>mk-on
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-zetr_ddl_i_exp_head.

        APPEND VALUE #( %tky            = <ls_entity>-%tky
                        %update         = if_abap_behv=>mk-on
                        %element-bukrs  = if_abap_behv=>mk-on
                        %msg            = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                                 text     = |Şirket kodu boş bırakılamaz| ) ) TO reported-zetr_ddl_i_exp_head.
        CONTINUE.
      ENDIF.

      IF check_company_code( iv_bukrs = <ls_entity>-bukrs
                             iv_actvt = cs_actvt-change ) = if_abap_behv=>auth-allowed.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %tky        = <ls_entity>-%tky
                      %update     = if_abap_behv=>mk-on
                      %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-zetr_ddl_i_exp_head.

      APPEND VALUE #( %tky            = <ls_entity>-%tky
                      %update         = if_abap_behv=>mk-on
                      %element-bukrs  = if_abap_behv=>mk-on
                      %msg            = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                               text     = |Şirket kodu { <ls_entity>-bukrs } için yetkiniz yok| ) ) TO reported-zetr_ddl_i_exp_head.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_company_code.
    ASSIGN mt_auth_cache[ bukrs = iv_bukrs actvt = iv_actvt ] TO FIELD-SYMBOL(<ls_cache>).
    IF sy-subrc = 0.
      rv_auth = <ls_cache>-auth.
      RETURN.
    ENDIF.

    AUTHORITY-CHECK OBJECT 'F_BKPF_BUK'
      ID 'BUKRS' FIELD iv_bukrs
      ID 'ACTVT' FIELD iv_actvt.

    rv_auth = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                        ELSE if_abap_behv=>auth-unauthorized ).

    INSERT VALUE #( bukrs = iv_bukrs
                    actvt = iv_actvt
                    auth  = rv_auth ) INTO TABLE mt_auth_cache.
  ENDMETHOD.

ENDCLASS.
