{# This model transforms the raw product data into a structured format suitable for analysis.

It uses an incremental materialization strategy to efficiently update the target table with new data. 
BUT this is a SCD type 2 implementation, so we will be using the merge strategy to handle updates and maintain historical data
into a snapshot of the product data, including fields for tracking when records were inserted and last updated.

So even though we are using the merge strategy, we will still be able to maintain historical data by keeping track of the insert and update timestamps
in the snapshot table. This allows us to see how the product data has changed over time, while still ensuring that we have the most up-to-date information in our transformed table.

This works because we are creating and storing a snapshot of the data at the time of transformation, and we can use the insert and update timestamps to track changes to the data over time
in the final layer.
#}


{{

config
  (

    materialized = "incremental",

    incremental_strategy = "merge",

    unique_key = "PRODUCT_ID",

    merge_exclude_columns = ["INSERT_DTS"],

    schema = "TRANSFORMED"

  )

}}

 

WITH product_raw AS

(

  SELECT 

    SOURCE_DATA:product_id AS PRODUCT_ID,

    SOURCE_DATA:product_name AS PRODUCT_NAME,

    SOURCE_DATA:category AS PRODUCT_CATEGORY,

    SOURCE_DATA:unit_price AS PRODUCT_PRICE,

    SOURCE_DATA:quantity AS PRODUCT_STOCK_QUANTITY,

    SOURCE_DATA:supplier_name AS PRODUCT_SUPPLIER_NAME,

    CURRENT_TIMESTAMP(6) AS INSERT_DTS,

    CURRENT_TIMESTAMP(6) AS UPDATE_DTS

FROM {{ ref('product_raw') }}

 

{% if is_incremental() %}

  WHERE INSERT_DTS > (SELECT MAX(INSERT_DTS) FROM {{this}})

{% endif %}

)

SELECT

  CAST(PRODUCT_ID AS INT) AS PRODUCT_ID,

  CAST(UPPER(PRODUCT_NAME) AS STRING) AS PRODUCT_NAME,

  CAST(UPPER(PRODUCT_CATEGORY) AS STRING) AS PRODUCT_CATEGORY,

  CAST(PRODUCT_PRICE AS FLOAT) AS PRODUCT_PRICE,

  CAST(PRODUCT_STOCK_QUANTITY AS INT) AS PRODUCT_STOCK_QUANTITY,

  CAST(UPPER(PRODUCT_SUPPLIER_NAME) AS STRING) AS PRODUCT_SUPPLIER_NAME,

  CAST(INSERT_DTS AS TIMESTAMP(6)) AS INSERT_DTS,

  CAST(UPDATE_DTS AS TIMESTAMP(6)) AS UPDATE_DTS

FROM product_raw