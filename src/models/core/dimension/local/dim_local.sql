{{
    config(
        materialized='incremental',
        unique_key='sk_local'
    )
}}

with

malha_geografica as ( 
    select * from {{ ref('base_malha_geografica') }}
),

staging as (
    select distinct uf, br, tipo_area
    from {{ ref('stg_ocorrencias') }}
),

enriched as (
    select
        malha_geografica.regiao_sigla,
        malha_geografica.regiao_nome,
        malha_geografica.uf_sigla,
        malha_geografica.uf_nome,
        staging.tipo_area,
        staging.br
    from staging
    left join malha_geografica
        on staging.uf = malha_geografica.uf_sigla
),

dimension as (
    select
        md5(
            uf_sigla  || '-' || 
            tipo_area || '-' ||
            br
        ) as sk_local, 
        regiao_sigla,
        regiao_nome,
        uf_sigla,
        uf_nome,
        tipo_area,
        br
    from enriched
)

select * from dimension

{% if is_incremental() %}
    where not exists (
        select 1 from {{ this }} as this
        where this.sk_local = dimension.sk_local
    )
{% endif %}
