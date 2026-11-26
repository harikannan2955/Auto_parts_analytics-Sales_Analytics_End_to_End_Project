
/*
 * FR7 - Executive Sales KPI View Layer
 * Consolidate FR-1 through FR-6 into a small, 
 * reusable set of SQL views a Sales Operations leadership audience could be handed directly the deliverable the rest of this document builds toward.
 * 
 */

---BQ01--- Monthly Sales Performance Growth
select * from vw_monthly_sales_performence vmsp

---BQ02--- Customer Segments
select * from vw_customer_segments vcs 

---BQ03--- Dealers Performance by Credit Utilization
select * from vw_dealers_performance vdp 

---BQ04--- Product & Category Performance
select * from mvw_category_performance vcp

select * from vw_category_performance vcp

select * from vw_product_performance vpp

---BQ05--- Sales Order Funnel Performance
select * from view_order_funnel_performance vofp 

---BQ06--- Sales Representatives Performance
select * from vw_sales_rep_performance vsrp 

---BQ07--- Regional & Warehouse Performance
select * from vw_regional_performance vrp

select * from vw_warehouse_performance vwp 


