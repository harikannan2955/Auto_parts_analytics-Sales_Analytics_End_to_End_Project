/*
 * FR6 - Sales Performance - Representative, Regions and Warehouses
 * Rank internal sales performance by employee and warehouse to identify who is driving-or dragging on - revenue
 * 
 */

---BQ01--- List the top 10 sales representatives ranked by realised revenue
with employees_revenue as(
select
	e.employee_id,
	e.first_name || ' ' || e.last_name  as emp_name,
	sum(so.total_amount)as total_revenue
from 
	employees e
join 
	sales_orders so on so.employee_id = e.employee_id and so.order_status = 'Delivered'
group by 
	e.employee_id ,
	emp_name 
),employees_rank as(
select *,
	dense_rank() over(order by total_revenue desc) as rank
from employees_revenue 
)
select * from employees_rank 
where rank<= 10
order by rank, employee_id 

---BQ02--- Rank top 3 regions based on average order value
with regional_orders as(
select
	w.region,
	sum(so.total_amount) as total_revenue,
	count(so.order_id) as total_delivered_orders,
	round(sum(so.total_amount) * 1.0 / nullif(count(so.order_id),0),2)as avg_order_values
from warehouses w 
join sales_orders so on so.warehouse_id = w.warehouse_id and so.order_status = 'Delivered'
group by w.region 
)
select *,
	row_number() over (order by avg_order_values desc) as rank
from regional_orders
limit 3

---BQ03--- List all warehouses ranked by utilization rate (highest first)
with warehouse_utilization as(
select 
	w.warehouse_id ,
	w.warehouse_name ,
	w.capacity_units ,
	count(so.order_id) as total_orders,
	round(count(so.order_id) * 100.0/ w.capacity_units ,2) as utilization_rate
from warehouses w 
join sales_orders so on so.warehouse_id = w.warehouse_id and so.order_status = 'Delivered'
group by
	w.warehouse_id ,
	w.warehouse_name ,
	w.capacity_units 
)
select *,
	rank() over(order by utilization_rate desc) as rank
from warehouse_utilization 

---BQ04--- Find and list out warehouses by return rate
with warehouse_return as (
select
	w.warehouse_id ,
	w.warehouse_name ,
	so.order_id,
	r.return_id,
	case when r.status in ('Refunded', 'Approved') then true else false end as return_status
from warehouses w 
join sales_orders so on so.warehouse_id =w.warehouse_id and so.order_status = 'Delivered'
left join "returns" r on r.order_id = so.order_id 
)
select 
	warehouse_id ,
	warehouse_name ,
	count(order_id) as delivered_orders,
	count(return_id) filter (where return_status) as returned_orders,
	round(count(return_id) filter (where return_status) * 100.0 / 
		nullif(count(order_id),0),2) as return_rate
from warehouse_return 
group by 
	warehouse_id ,
	warehouse_name 
order by 
	return_rate desc