CLASS lhc_zetr_ddl_c_bil_doc DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS releasetoaccountingbildoc FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_c_bil_doc~releasetoaccountingbildoc.

ENDCLASS.

CLASS lhc_zetr_ddl_c_bil_doc IMPLEMENTATION.

  METHOD releasetoaccountingbildoc.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zetr_ddl_c_exp_header DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    METHODS searchbankaccount FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_c_exp_header~searchbankaccount.




ENDCLASS.

CLASS lhc_zetr_ddl_c_exp_header IMPLEMENTATION.

  METHOD searchbankaccount.



  ENDMETHOD.
ENDCLASS.

CLASS lhc_zetr_ddl_c_exp_invh DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS navigatednewpage FOR MODIFY
      IMPORTING keys FOR ACTION zetr_ddl_c_exp_invh~navigatednewpage.


ENDCLASS.

CLASS lhc_zetr_ddl_c_exp_invh IMPLEMENTATION.

  METHOD navigatednewpage.
  ENDMETHOD.

ENDCLASS.