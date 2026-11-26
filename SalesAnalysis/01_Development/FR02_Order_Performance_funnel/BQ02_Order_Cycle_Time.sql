select * from sales_orders so 

select * from shipments s 

---Ensure duplicate Orders---
select 
	order_id,
	count(*)
from sales_orders so 
group by order_id 
having count(*) > 1

--- Step 1 - Calculate Shipping Cycle
  select 
  		so.order_id, 
  		so.channel, 
  		so.order_date,
  		s.ship_date,
  		s.ship_date - so.order_date::date as shipping_days
  from sales_orders so
  left join shipments s on s.order_id = so.order_id
  where s.ship_date is not null
  
  ---step 2 - Calculate Delivery Cycle
  select 
  		so.order_id, 
  		so.channel, 
  		so.order_date,
  		s.delivery_date,
  		s.delivery_date - so.order_date::date as delivery_days
  from sales_orders so
  left join shipments s on s.order_id = so.order_id
  where s.delivery_date is not null
  
  ---step 3 - Combining Shipping & Delivery Cycle and Calculate Avg/Median
  with Shipping_cycle as(
	 select 
  		so.order_id, 
  		so.channel, 
  		so.order_date,
  		s.ship_date,
  		s.ship_date - so.order_date::date as shipping_days
  	from sales_orders so
  	left join shipments s on s.order_id = so.order_id
  	where s.ship_date is not null
  ), Delivery_cycle as (
  	select 
  		so.order_id, 
  		so.channel, 
  		so.order_date,
  		s.delivery_date,
  		s.delivery_date - so.order_date::date as delivery_days
  	from sales_orders so
  	left join shipments s on s.order_id = so.order_id
  	where s.delivery_date is not null
  )
  select
  	sc.channel,
  	round(avg(sc.shipping_days),2) as avg_shipping_cycle,
  	percentile_cont(0.5) within group (order by shipping_days) as median_shipping_cycle,
  	round(avg(dc.delivery_days),2) as avg_delivery_cycle,
  	percentile_cont(0.5) within group (order by delivery_days) as median_delivery_cycle
  from 
  	Shipping_cycle as sc
  left join 
 	Delivery_cycle as dc on sc.order_id = dc.order_id
 group by
 	sc.channel
  
  