select * from "returns" r

select distinct status from "returns" r 

select * from return_lines rl 

select * from sales_orders so

select * from sales_order_lines sol 

select * from part_categories pc

with return_orders as (
	select 
		sol.*,
		so.channel,
		pc.category_name,
		case when r.status in ('Approved','Refunded') then true else false end as refund_status,
		case when r.status in ('Approved','Refunded') then rl.refund_amount else 0 end as refund_amount
	from sales_order_lines sol
	join sales_orders so  on so.order_id =sol.order_id and so.order_status = 'Delivered'
	join parts p on p.part_id = sol.part_id
	join part_categories pc on pc.category_id =p.category_id 
	left join  return_lines rl on rl.order_line_id = sol.order_line_id 
	left join "returns" r on r.return_id = rl.return_id 
)
select 
	coalesce(ro.channel,'All Channels') as channel,
	coalesce(ro.category_name, 'All Categories') as category_name,
	count(*) as delivered_orders,
	count(*) filter (where refund_status) as returned_orders,
	round(count(*) filter (where refund_status)* 100.0/count(*),2) as return_rate,
	sum(refund_amount)as total_refund,
	round(sum(refund_amount)* 100.0 / nullif(sum(line_total),0),2) as refund_rate
from return_orders ro
group by grouping sets(
 	(channel,category_name),
 	(channel),
 	(category_name)
 )
 order by 
	channel,category_name