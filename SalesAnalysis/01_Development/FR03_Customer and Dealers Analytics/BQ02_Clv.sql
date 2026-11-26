--- Saving Customer Segments

create view customer_segment as
with latest_data as(
	select max(order_date)::date as business_last_order
	from sales_orders so 
),customer_data as(
select 
	so.customer_id ,
	max(so.order_date)::date as customer_last_order,
	count(*) as frequency,
	sum(so.total_amount ) as monetary
from 
	sales_orders so
where 
	so.customer_id is not null
group by 
	so.customer_id
), rfm_values as(
select
	cd.customer_id,
	ld.business_last_order - cd.customer_last_order as recency,
	cd.frequency, 
	cd.monetary 
from customer_data cd
cross join latest_data ld
),rfm_scores as(
select *,
	ntile(5) over(order by recency desc) as rscore,
	ntile(5) over(order by frequency asc) as fscore,
	ntile(5) over(order by monetary asc) as mscore,
	ntile(10) over(order by monetary asc) as decile_value
from rfm_values 
)
select  
	customer_id,
	rscore + fscore + mscore as rfm_score,
	case 
		when rscore = 5 and fscore = 5 and mscore = 5 then 'Champion'
		when rscore >=4 and fscore >=3 then 'Loyal'
		when rscore >=2 and fscore <=2 then 'Risk'
		when rscore = 1 and fscore =1 then 'Lost'
		else 'Intermediate'
	end as RFM_Segment
from 
	rfm_scores

select * from customer_segment cs 


select * from sales_orders so 
/*
 * Customer LifeTime Value (Clv) = AoV * Purchase Frequency * Life Span
 * Average Order Value (AoV) = Total Revenue / Total Orders
 * Purchase Frequency = Total Orders / Life Span
 * Life Span = Last Order Date - First Order Date (Range)
 */

create view customer_clv as
with customer_orders as(
  select 
  	so.customer_id,
  	sum(so.total_amount) as total_revenue,
  	count(*)as total_orders,
  	(max(order_date)::date - min(order_date)::date) * 1.0/100 as life_span
  from 
  	sales_orders so
  group by 
  	so.customer_id 
 ),clv_vaues as(
 select 
 	customer_id,
 	total_revenue / nullif(total_orders,0) as AoV,
 	total_orders * 1.0 / nullif(life_span,0) as Purchase_frequncy,
 	life_span
 from customer_orders
 )
 select 
 	customer_id,
    aov * purchase_frequncy *life_span as Clv  
 from clv_vaues
 
 select * from customer_clv cc 
 
 
 --- Clv Segment
 select 
 	cs.rfm_segment ,
 	sum(cc.clv ) as total_clv,
 	avg(cc.clv ) as Avg_clv
 from customer_segment cs 
 left join customer_clv cc on cc.customer_id = cs.customer_id 
 group by cs.rfm_segment 
 