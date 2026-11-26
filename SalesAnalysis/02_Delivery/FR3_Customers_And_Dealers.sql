/*
 * FR3 - Customer & Dealer Sales Analytics
 * Turn the two customer masters - dealers and retail customers - 
 * into a segmentation the business can actually act on.
 * 
 */

---BQ01--- RFM segments for retail customers - who sits in the top decile?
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
	where decile_value = 10
	order by 
		rfm_score desc
	
---BQ02--- An approximate CLV per customer and per segment
 select 
	 	cs.rfm_segment ,
	 	sum(cc.clv ) as total_clv,
	 	round(avg(cc.clv ),2) as Avg_clv
 from customer_segment cs 
 left join customer_clv cc on cc.customer_id = cs.customer_id 
 group by cs.rfm_segment 
 order by 
 		---avg_clv desc
 		---total_clv desc
 		
	 
---BQ03--- Cohort retention by signup month - what share of a cohort is still ordering N months on?
 with cohort_months as (
	select
		generate_series(
			(select min(signup_date)::date from retail_customers),
			(select max(order_date)::date from sales_orders),
			interval '1 month'
		)::date as cohort_month,
		(select max(order_date)::date from sales_orders so )as last_order_month
	), signup_months as(
	select *,
		(extract('year' from last_order_month)-extract('year' from cohort_month)) * 12  + 
		(extract('month' from last_order_month)-extract('month' from cohort_month)) as signup_since_months
	from cohort_months
	),signup_month_table  as(
	select *,
		generate_series(1,signup_since_months) as signup_since
	from signup_months
	), cohort_customers as (
	select
		smt.cohort_month,
		smt.signup_since,
		rc.customer_id
	from
		signup_month_table smt
	left join
		retail_customers rc on smt.cohort_month = date_trunc('month',rc.signup_date)
	),total_cohort_customers as(
	select *,
		count(customer_id) over(partition by cohort_month, signup_since) as cohort_customers
	from cohort_customers 
	),customer_orders as(
	select 
		tcc.*,
		count(so.*) as total_orders
	from 
		total_cohort_customers tcc
	left join
		sales_orders so on
		date_trunc('month', so.order_date) = tcc.cohort_month + interval '1 month' *(signup_since -1) and
		so.customer_id = tcc.customer_id
	group by
		tcc.cohort_month,tcc.signup_since,tcc.customer_id,tcc.cohort_customers
	), cohort_retention as(
	select 
		cohort_month,
		signup_since,
		cohort_customers,
		count(customer_id) as retained_customers
	from customer_orders
	where total_orders != 0
	group by
		cohort_month,
		signup_since,
		cohort_customers
	order by
		cohort_month,
		signup_since,
		cohort_customers
	)
	select 
		cohort_month,
		signup_since,
		round(retained_customers * 1.0 / nullif(cohort_customers, 0),2) as retained_pct
	from cohort_retention

---BQ04--- How does dealer tier performance differ in terms of average credit limit,average delivered revenue per dealer, and credit utilisation?
with dealers_data as(
	select 
		d.dealer_tier,
		d.dealer_id,
		d.credit_limit,
		sum(so.total_amount) as total_revenue
	from dealers d 
	left join sales_orders so on so.dealer_id = d.dealer_id
	where so.dealer_id is not null and so.order_status = 'Delivered'
	group by 
		d.dealer_tier,
		d.dealer_id,
		d.credit_limit
	)
	select 
		dealer_tier,
		round(avg(credit_limit)) as avg_credit,
		round(avg(total_revenue)) as avg_revenue,
		round(avg(total_revenue) * 100.0/ nullif(avg(credit_limit),null),2) as credit_usage
	from 
		dealers_data 
	group by 
		dealer_tier 
		
---BQ05--- Which acquisition_channel produces the highest-value customers?
select *
from retail_customers rc 

select 
	rc.acquisition_channel ,
	count(distinct rc.customer_id ) as total_customers,
	sum(so.total_amount) filter (where order_status = 'Delivered')as total_revenue,
	round(sum(so.total_amount) filter (where order_status = 'Delivered') * 1.0 /
	nullif(count(distinct rc.customer_id ),0),2) as revenue_per_customer
from 
	retail_customers rc 
left join 
	sales_orders so  on so.customer_id = rc.customer_id
group by 
	rc.acquisition_channel 
order by 
	revenue_per_customer desc