/*
 * Cancelled_percentage=Cancelled_revenue * 100.0/Booked_revenue + Cancelled_revenue
 * Discount_amount= Discount_amount *100.0/Gross amount
 */
select *
	from sales_orders so
	
with calculated_table as(
	select
	    date_trunc('month',so.order_date )::date as month_start,
	    sum(so.total_amount) filter(where so.order_status ='Delivered') as Booked_revenue,
	    sum(so.total_amount) filter(where so.order_status ='Cancelled') as Cancelled_revenue,
	    sum(so.discount_amount) filter(where so.order_status ='Delivered') as Discount_amount,
	    sum(so.subtotal) filter(where so.order_status ='Delivered') as gross_amount
	from
		sales_orders so 
	group by 
		month_start 
	order by
		month_start 
)
select 
	month_start,
	cancelled_revenue,
	round((Cancelled_revenue * 100.0)/
	nullif((Booked_revenue + Cancelled_revenue),0),2) as cancelled_pct,
	discount_amount,
	round((Discount_amount * 100.0)/
	nullif(gross_amount,0),2) as discount_pct
from
	calculated_table 
order by
	month_start 