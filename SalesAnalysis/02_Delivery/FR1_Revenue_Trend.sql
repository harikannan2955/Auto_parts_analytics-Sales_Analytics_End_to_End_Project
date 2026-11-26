/*
 * FR1 - Revenue and Sales Trend Analysis
 * Esatablish the top_line revenue baseline and show how it moves across channel,
 * region and time -- the number every other module gets checked against,
 */

---BQ01--- Total recognised revenue by year and month, with MoM and YoY growth
with month_spine as(select 
   generate_series(
      (select min(order_date)::date from sales_orders),
      (select max(order_date)::date from sales_orders),
      interval '1 Month'
      )::date as month_start
   ), revenue_data as (
       select
         date_trunc('month',so.order_date):: date as month_start,
         sum(so.total_amount) as revenue
       from sales_orders so
       where order_status = 'Delivered'
       group by month_start 
       order by month_start
    )
    select
       ms.month_start,
       rd.revenue,
       coalesce(round((rd.revenue -lag(rd.revenue) over(order by ms.month_start asc)) * 100.0/
       lag(rd.revenue) over(order by ms.month_start asc),2),0) as MoM_growth,
       coalesce(round((rd.revenue -lag(rd.revenue,12) over(order by ms.month_start asc)) * 100.0/
       lag(rd.revenue,12) over(order by ms.month_start asc),2),0) as YoY_growth
    from month_spine ms 
    left join revenue_data rd on ms.month_start = rd.month_start

--- BQ02--- Calculate Average Order Value & Volume By Channel
select * from sales_orders so

select 
     channel,
     round(avg(so.total_amount),2) as avg_value,
     count(so.order_id ) as Volume
from
    sales_orders so
where 
    so.order_status = 'Delivered'
group by
		channel

--- BQ03 --- Revenue leaders and laggards by region
with regional_data as(
   select 
		so.channel,
		so.total_amount,
		coalesce(d.region ,rc.region ) as region 
	from
		sales_orders so
	left join
    	dealers d on d.dealer_id =so.dealer_id 
	left join
 		retail_customers rc on rc.customer_id = so.customer_id
)
select 
	coalesce(region,'Grand Total') as Region,
	sum(total_amount ) filter(where channel = 'RETAIL') as retail,
	sum(total_amount ) filter(where channel = 'ONLINE') as online,
	sum(total_amount ) filter(where channel = 'DEALER') as dealer,
	sum(total_amount ) as total_revenue
from
	regional_data 
group by
		rollup(region)
order by
		grouping(region),
		total_revenue  DESC

--- BQ04 --- Revenue lost to cancellations, and discount rate as a % of gross	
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
	---cancelled_pct desc
	---discount_pct desc
	