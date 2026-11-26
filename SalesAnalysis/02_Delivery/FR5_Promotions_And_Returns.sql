/*
 * FR5 - Promotions & Returns Impact on Sales
 * Quantify what promotional discounting is actually buying the business in incremental sales, 
 * and how much return activity is eroding net revenue.
 *
 */

---BQ01--- Promo-code redemption rate and average discount depth (discount_amount + subtotal) by promotion.
select * from sales_orders so

with total_orders as(
select count(so.*) as delivered_orders
from sales_orders so 
where so.order_status = 'Delivered'
)
select 
	pr.promotion_id,
	pr.promo_code,
	pr.discount_type,
	pr.discount_value,
	count(so.order_id) as redemption_count,	
	round(count(so.order_id) * 100.0/ nullif(tot.delivered_orders,0),2) as redumption_rate,
	round(sum(so.discount_amount) * 100.0/ nullif(sum(so.subtotal),0),2) as avg_discount_depth
from promotions pr
left join sales_orders so on pr.promotion_id = so.promotion_id and so.order_status = 'Delivered'
cross join total_orders tot
group by 
	pr.promotion_id ,
	pr.promo_code ,
	pr.discount_type ,
	pr.discount_value ,
	tot.delivered_orders 
order by 
	redumption_rate desc, avg_discount_depth asc
	
---BQ02--- Does promoted order value/volume outperform non-promoted, net of the discount given?
select 
	case when so.promotion_id is not null then 'Promoted' else 'Not Promoted' end as promo_flag,
	count(*) as order_volume,
	round(avg(so.subtotal),2)as avg_gross_value,
	round(avg(so.discount_amount),2)as avg_discount_value,
	round(avg(so.total_amount),2) as avg_net_value
from 
	sales_orders so 
where
	so.order_status = 'Delivered'
group by
	promo_flag 
	
---BQ03--- Return rate by category and channel, and its dollar impact on net sales (refund_amount).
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
	return_rate desc	
    ---channel,category_name
	
---BQ04--- Most common return reasons, and which products or channels concentrate them
--- 1. Most common reason
select 
	r.reason ,
	count(*) as total_reason
from "returns" r 
group by 
	r.reason 
order by 
	total_reason desc
limit 1

---2. Product 
select 
	r.reason ,
	sol.part_id ,
	count(*) as total_reason
from "returns" r 
join return_lines rl on r.return_id = rl.return_id 
join sales_order_lines sol on sol.order_line_id = rl.order_line_id  
group by 
	r.reason ,
	sol.part_id 
order by 
	total_reason desc
	
---3. Sales Channel
select 
	r.reason ,
	so.channel,
	count(*) as total_reason
from "returns" r
join sales_orders so on so.order_id = r.order_id 
group by 
	r.reason,
	so.channel 
order by 
	total_reason desc