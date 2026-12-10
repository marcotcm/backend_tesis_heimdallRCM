-- =================================================================================
-- HEIMDALL RCM — ESQUEMA COMPLETO DE BASE DE DATOS (PostgreSQL / Supabase)
-- Ordenado estrictamente por dependencias de llaves foráneas.
-- Sincronizado con los 18 modelos ORM SQLAlchemy (incluye MRO, Costos e ISA-18.2).
-- =================================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =================================================================================
-- 0. TIPOS ENUMERADOS (ENUMS)
-- =================================================================================
CREATE TYPE public.turn AS ENUM ('daytime', 'nighttime');
CREATE TYPE public.user_role AS ENUM ('admin', 'rcm_engineer', 'technical_auditor');

-- =================================================================================
-- 1. TABLA: users (Vinculada 1:1 con auth.users de Supabase Auth)
-- =================================================================================
CREATE TABLE public.users (
  id uuid NOT NULL,
  email character varying NOT NULL UNIQUE,
  first_name character varying NOT NULL,
  last_name character varying NOT NULL,
  identification_id character varying NOT NULL UNIQUE,
  birth_date date,
  phone_number character varying,
  employee_badge character varying UNIQUE,
  role public.user_role NOT NULL DEFAULT 'rcm_engineer'::public.user_role,
  work_shift public.turn NOT NULL DEFAULT 'daytime'::public.turn,
  specialty character varying,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  deleted_at timestamp with time zone,

  CONSTRAINT users_pkey PRIMARY KEY (id),
  CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT chk_users_identification_id CHECK (identification_id ~ '^[VEP]-[0-9]{6,9}$'),
  CONSTRAINT chk_users_phone_number CHECK (phone_number IS NULL OR phone_number ~ '^(\+58|0)(412|414|424|416|426|2[0-9]{2})[0-9]{7}$'),
  CONSTRAINT chk_users_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  CONSTRAINT chk_users_adult CHECK (birth_date IS NULL OR birth_date <= CURRENT_DATE - INTERVAL '18 years')
);

-- =================================================================================
-- 2. TABLA: user_push_tokens (Dispositivos móviles Expo Push Notifications)
-- =================================================================================
CREATE TABLE public.user_push_tokens (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  token text NOT NULL UNIQUE,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_seen_at timestamp with time zone,

  CONSTRAINT user_push_tokens_pkey PRIMARY KEY (id),
  CONSTRAINT user_push_tokens_user_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE
);

-- =================================================================================
-- 3. TABLA: notifications ( Centro de notificaciones WebSockets + Push )
-- =================================================================================
CREATE TABLE public.notifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid,
  title character varying NOT NULL,
  message text NOT NULL,
  notification_type character varying NOT NULL,
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT notifications_pkey PRIMARY KEY (id),
  CONSTRAINT notifications_user_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE
);

-- =================================================================================
-- 4. TABLA: equipment_taxonomy (Jerarquía ISO 14224: planta -> sistema -> subsistema -> componente)
-- =================================================================================
CREATE TABLE public.equipment_taxonomy (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  parent_id uuid,
  name character varying NOT NULL,
  level character varying NOT NULL,
  description text,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  deleted_at timestamp with time zone,

  CONSTRAINT taxonomy_pkey PRIMARY KEY (id),
  CONSTRAINT taxonomy_parent_fkey FOREIGN KEY (parent_id) REFERENCES public.equipment_taxonomy(id) ON DELETE CASCADE,
  CONSTRAINT taxonomy_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL,
  CONSTRAINT chk_taxonomy_name_not_empty CHECK (TRIM(name) <> ''),
  CONSTRAINT chk_taxonomy_level CHECK (level IN ('planta', 'sistema', 'subsistema', 'componente'))
);

-- =================================================================================
-- 5. TABLA: equipments (Inventario Maestro de Activos Industriales)
-- =================================================================================
CREATE TABLE public.equipments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  taxonomy_id uuid NOT NULL,
  tag_number character varying NOT NULL UNIQUE,
  name character varying NOT NULL,
  brand character varying,
  model character varying,
  equipment_type character varying NOT NULL,
  operational_status character varying NOT NULL DEFAULT 'operational',
  technical_specifications jsonb,
  function_description text,
  usage_time integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid NOT NULL,
  updated_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  deleted_at timestamp with time zone,

  CONSTRAINT equipments_pkey PRIMARY KEY (id),
  CONSTRAINT equipments_taxonomy_fkey FOREIGN KEY (taxonomy_id) REFERENCES public.equipment_taxonomy(id) ON DELETE RESTRICT,
  CONSTRAINT equipments_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT equipments_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id) ON DELETE SET NULL,
  CONSTRAINT chk_equipments_name_not_empty CHECK (TRIM(name) <> ''),
  CONSTRAINT chk_equipments_tag_not_empty CHECK (TRIM(tag_number) <> ''),
  CONSTRAINT chk_equipments_type CHECK (equipment_type IN ('Estatico', 'Rotativo', 'Electrico', 'Instrumentacion')),
  CONSTRAINT chk_equipments_status CHECK (operational_status IN ('operational', 'standby', 'under_maintenance', 'failed'))
);

-- =================================================================================
-- 6. TABLA: equipment_metrics_history (Telemetría e Inspecciones de Condición)
-- =================================================================================
CREATE TABLE public.equipment_metrics_history (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  temperature_celsius numeric,
  vibration_mm_s numeric,
  operating_hours numeric,
  specific_metrics jsonb,
  notes text,
  recorded_by uuid NOT NULL,
  recorded_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT metrics_pkey PRIMARY KEY (id),
  CONSTRAINT metrics_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT metrics_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_metrics_temp CHECK (temperature_celsius IS NULL OR (temperature_celsius BETWEEN -50 AND 1000)),
  CONSTRAINT chk_metrics_vib CHECK (vibration_mm_s IS NULL OR vibration_mm_s >= 0)
);

-- =================================================================================
-- 7. TABLA: fmea_analyses (Estudios AMEF / FMEA según SAE JA1011)
-- =================================================================================
CREATE TABLE public.fmea_analyses (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  title character varying NOT NULL,
  status character varying NOT NULL DEFAULT 'PENDIENTE',
  severity character varying,
  frequency character varying,
  detectability character varying,
  description text NOT NULL,
  causes jsonb NOT NULL DEFAULT '[]'::jsonb,
  effects jsonb NOT NULL DEFAULT '[]'::jsonb,
  current_controls jsonb NOT NULL DEFAULT '[]'::jsonb,
  recommended_actions jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fmea_pkey PRIMARY KEY (id),
  CONSTRAINT fmea_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT fmea_created_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT
);

-- =================================================================================
-- 8. TABLA: failure_history (Bitácora de Fallas Funcionales y Paradas)
-- =================================================================================
CREATE TABLE public.failure_history (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  failure_date timestamp with time zone NOT NULL,
  failure_mode character varying NOT NULL,
  severity character varying NOT NULL,
  description text NOT NULL,
  metric_at_failure_id uuid,
  fmea_analysis_id uuid,
  downtime_hours numeric,
  reported_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT failures_pkey PRIMARY KEY (id),
  CONSTRAINT failures_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT failures_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT failures_metric_fkey FOREIGN KEY (metric_at_failure_id) REFERENCES public.equipment_metrics_history(id) ON DELETE RESTRICT,
  CONSTRAINT failures_fmea_fkey FOREIGN KEY (fmea_analysis_id) REFERENCES public.fmea_analyses(id) ON DELETE SET NULL,
  CONSTRAINT chk_failures_severity CHECK (severity IN ('Critico', 'Alto', 'Medio', 'Bajo')),
  CONSTRAINT chk_failures_downtime CHECK (downtime_hours IS NULL OR downtime_hours >= 0)
);

-- =================================================================================
-- 9. TABLA: maintenances (Planes Maestros de Mantenimiento)
-- =================================================================================
CREATE TABLE public.maintenances (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  title character varying NOT NULL,
  maintenance_type character varying NOT NULL,
  description text,
  frequency_days integer,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT maintenances_pkey PRIMARY KEY (id),
  CONSTRAINT maintenances_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT maintenances_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_maintenance_type CHECK (maintenance_type IN ('Preventivo', 'Predictivo', 'Correctivo', 'Adaptativo (IA)')),
  CONSTRAINT chk_maintenance_frequency CHECK (frequency_days IS NULL OR frequency_days > 0)
);

-- =================================================================================
-- 10. TABLA: work_orders (Órdenes de Trabajo Operativas)
-- =================================================================================
CREATE TABLE public.work_orders (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  maintenance_id uuid NOT NULL,
  assigned_to uuid,
  status character varying NOT NULL DEFAULT 'Pendiente',
  priority character varying NOT NULL DEFAULT 'Normal',
  scheduled_for timestamp with time zone,
  started_at timestamp with time zone,
  completed_at timestamp with time zone,
  technician_notes text,
  labor_hours numeric(10, 2) DEFAULT 0,
  labor_cost numeric(12, 2) DEFAULT 0,
  parts_cost numeric(12, 2) DEFAULT 0,
  downtime_hours numeric(10, 2) DEFAULT 0,
  estimated_downtime_cost numeric(12, 2) DEFAULT 0,
  created_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT work_orders_pkey PRIMARY KEY (id),
  CONSTRAINT work_orders_maintenance_fkey FOREIGN KEY (maintenance_id) REFERENCES public.maintenances(id) ON DELETE CASCADE,
  CONSTRAINT work_orders_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES public.users(id) ON DELETE SET NULL,
  CONSTRAINT work_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_wo_status CHECK (status IN ('Pendiente', 'En Proceso', 'Terminado', 'Cancelado')),
  CONSTRAINT chk_wo_priority CHECK (priority IN ('Baja', 'Normal', 'Alta', 'Urgente'))
);

-- =================================================================================
-- 11. TABLA: maintenance_history (Actas Inmutables de Ejecución en Campo)
-- =================================================================================
CREATE TABLE public.maintenance_history (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  work_order_id uuid,
  was_failure_driven boolean NOT NULL DEFAULT false,
  failure_id uuid,
  execution_date timestamp with time zone NOT NULL,
  action_taken text NOT NULL,
  replaced_parts jsonb,
  real_downtime_hours numeric,
  start_metric_id uuid,
  end_metric_id uuid,
  executed_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT maint_history_pkey PRIMARY KEY (id),
  CONSTRAINT maint_history_equip_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT maint_history_wo_fkey FOREIGN KEY (work_order_id) REFERENCES public.work_orders(id) ON DELETE SET NULL,
  CONSTRAINT maint_history_failure_fkey FOREIGN KEY (failure_id) REFERENCES public.failure_history(id) ON DELETE SET NULL,
  CONSTRAINT maint_history_exec_fkey FOREIGN KEY (executed_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT maint_start_metric_fkey FOREIGN KEY (start_metric_id) REFERENCES public.equipment_metrics_history(id) ON DELETE RESTRICT,
  CONSTRAINT maint_end_metric_fkey FOREIGN KEY (end_metric_id) REFERENCES public.equipment_metrics_history(id) ON DELETE RESTRICT,
  CONSTRAINT chk_maint_hist_downtime CHECK (real_downtime_hours IS NULL OR real_downtime_hours >= 0)
);

-- =================================================================================
-- 12. TABLA: equipment_criticality (Matriz de Criticidad 1:1 por Activo)
-- =================================================================================
CREATE TABLE public.equipment_criticality (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL UNIQUE,
  safety_impact_score integer NOT NULL,
  environmental_impact_score integer NOT NULL,
  operational_impact_score integer NOT NULL,
  maintenance_cost_score integer NOT NULL,
  rpn_score integer NOT NULL,
  criticality_level character varying NOT NULL,
  evaluated_by uuid NOT NULL,
  evaluated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT criticality_pkey PRIMARY KEY (id),
  CONSTRAINT criticality_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT criticality_evaluated_fkey FOREIGN KEY (evaluated_by) REFERENCES public.users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_criticality_level CHECK (criticality_level IN ('Alta', 'Media', 'Baja'))
);

-- =================================================================================
-- 13. TABLA: ai_recommendations (Diagnósticos Predictivos y Planes Generados por IA)
-- =================================================================================
CREATE TABLE public.ai_recommendations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  trigger_source character varying NOT NULL,
  trigger_reference_id uuid,
  recommendation_text text NOT NULL,
  confidence_score numeric(5, 2) NOT NULL,
  prediction_type character varying NOT NULL,
  status character varying NOT NULL DEFAULT 'Pendiente',
  resolved_by uuid,
  resolved_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT ai_recs_pkey PRIMARY KEY (id),
  CONSTRAINT ai_recs_equipment_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT ai_recs_resolved_fkey FOREIGN KEY (resolved_by) REFERENCES public.users(id) ON DELETE SET NULL,
  CONSTRAINT chk_ai_confidence CHECK (confidence_score >= 0 AND confidence_score <= 100),
  CONSTRAINT chk_ai_status CHECK (status IN ('Pendiente', 'Aceptada', 'Rechazada'))
);

-- =================================================================================
-- 14. TABLA: ai_corrections (Retroalimentación Experta / Human-in-the-Loop)
-- =================================================================================
CREATE TABLE public.ai_corrections (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  recommendation_id uuid NOT NULL UNIQUE,
  corrected_text text NOT NULL,
  corrected_by uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT ai_corrections_pkey PRIMARY KEY (id),
  CONSTRAINT ai_corrections_rec_fkey FOREIGN KEY (recommendation_id) REFERENCES public.ai_recommendations(id) ON DELETE CASCADE,
  CONSTRAINT ai_corrections_user_fkey FOREIGN KEY (corrected_by) REFERENCES public.users(id) ON DELETE RESTRICT
);

-- =================================================================================
-- 15. TABLA: spare_parts (Catálogo e Inventario de Repuestos MRO)
-- =================================================================================
CREATE TABLE public.spare_parts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  sku character varying(80) NOT NULL UNIQUE,
  name character varying(200) NOT NULL,
  description text,
  category character varying(80) NOT NULL DEFAULT 'General',
  unit_of_measure character varying(30) NOT NULL DEFAULT 'unidad',
  stock_qty numeric(12, 2) NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
  min_stock_qty numeric(12, 2) NOT NULL DEFAULT 0 CHECK (min_stock_qty >= 0),
  unit_cost numeric(12, 2) NOT NULL DEFAULT 0 CHECK (unit_cost >= 0),
  warehouse_location character varying(120),
  supplier character varying(160),
  taxonomy_id uuid,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT spare_parts_pkey PRIMARY KEY (id),
  CONSTRAINT spare_parts_taxonomy_fkey FOREIGN KEY (taxonomy_id) REFERENCES public.equipment_taxonomy(id) ON DELETE SET NULL,
  CONSTRAINT spare_parts_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL
);

-- =================================================================================
-- 16. TABLA: work_order_parts (Consumo de Repuestos por Orden de Trabajo)
-- =================================================================================
CREATE TABLE public.work_order_parts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  work_order_id uuid NOT NULL,
  spare_part_id uuid NOT NULL,
  quantity_used numeric(12, 2) NOT NULL CHECK (quantity_used > 0),
  unit_cost_snapshot numeric(12, 2) NOT NULL DEFAULT 0,
  total_cost numeric(12, 2) NOT NULL DEFAULT 0,
  notes text,
  recorded_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT work_order_parts_pkey PRIMARY KEY (id),
  CONSTRAINT work_order_parts_wo_fkey FOREIGN KEY (work_order_id) REFERENCES public.work_orders(id) ON DELETE CASCADE,
  CONSTRAINT work_order_parts_part_fkey FOREIGN KEY (spare_part_id) REFERENCES public.spare_parts(id) ON DELETE RESTRICT,
  CONSTRAINT work_order_parts_user_fkey FOREIGN KEY (recorded_by) REFERENCES public.users(id) ON DELETE SET NULL
);

-- =================================================================================
-- 17. TABLA: industrial_alarms (Consola y Máquina de Estados ISA-18.2)
-- =================================================================================
CREATE TABLE public.industrial_alarms (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL,
  metric_key character varying(80) NOT NULL,
  state character varying(24) NOT NULL DEFAULT 'ACTIVE_UNACK',
  priority character varying(16) NOT NULL DEFAULT 'P2_HIGH',
  message text NOT NULL,
  trigger_value numeric(12, 3),
  threshold_value numeric(12, 3),
  occurrence_count integer NOT NULL DEFAULT 1,
  acknowledged_by uuid,
  acknowledged_at timestamp with time zone,
  ack_notes text,
  shelved_until timestamp with time zone,
  triggered_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_seen_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  cleared_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT industrial_alarms_pkey PRIMARY KEY (id),
  CONSTRAINT industrial_alarms_equip_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE,
  CONSTRAINT industrial_alarms_ack_user_fkey FOREIGN KEY (acknowledged_by) REFERENCES public.users(id) ON DELETE SET NULL
);

-- =================================================================================
-- 18. TABLA: equipment_metrics_hourly (Rollups Time-Series Pre-Agregados por Hora)
-- =================================================================================
CREATE TABLE public.equipment_metrics_hourly (
  equipment_id uuid NOT NULL,
  bucket_hour timestamp with time zone NOT NULL,
  sample_count integer NOT NULL DEFAULT 0,
  avg_vibration numeric(10, 3),
  max_vibration numeric(10, 3),
  avg_temperature numeric(10, 3),
  max_temperature numeric(10, 3),
  avg_pressure numeric(10, 3),
  max_pressure numeric(10, 3),
  updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT equipment_metrics_hourly_pkey PRIMARY KEY (equipment_id, bucket_hour),
  CONSTRAINT equipment_metrics_hourly_equip_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipments(id) ON DELETE CASCADE
);

-- =================================================================================
-- ÍNDICES DE RENDIMIENTO GLOBALES
-- =================================================================================
CREATE INDEX idx_equipments_tag ON public.equipments (tag_number);
CREATE INDEX idx_equipments_status ON public.equipments (operational_status);
CREATE INDEX idx_wo_status ON public.work_orders (status);
CREATE INDEX idx_wo_assigned ON public.work_orders (assigned_to);
CREATE INDEX idx_wo_maintenance ON public.work_orders (maintenance_id);
CREATE INDEX idx_metrics_equipment ON public.equipment_metrics_history (equipment_id);
CREATE INDEX idx_metrics_date ON public.equipment_metrics_history (recorded_at);
CREATE INDEX idx_metrics_history_eq_ts ON public.equipment_metrics_history (equipment_id, recorded_at DESC);
CREATE INDEX idx_failures_equipment ON public.failure_history (equipment_id);
CREATE INDEX idx_maint_hist_equip ON public.maintenance_history (equipment_id);
CREATE INDEX idx_fmea_equipment ON public.fmea_analyses (equipment_id);
CREATE INDEX idx_fmea_status ON public.fmea_analyses (status);
CREATE INDEX idx_ai_recs_equipment ON public.ai_recommendations (equipment_id);
CREATE INDEX idx_ai_recs_status ON public.ai_recommendations (status);
CREATE INDEX idx_notifications_user ON public.notifications (user_id);
CREATE INDEX idx_user_push_tokens_user_active ON public.user_push_tokens (user_id) WHERE is_active = true;
CREATE INDEX idx_spare_parts_sku ON public.spare_parts (sku);
CREATE INDEX idx_spare_parts_taxonomy ON public.spare_parts (taxonomy_id);
CREATE INDEX idx_spare_parts_active ON public.spare_parts (is_active);
CREATE INDEX idx_work_order_parts_wo ON public.work_order_parts (work_order_id);
CREATE INDEX idx_work_order_parts_part ON public.work_order_parts (spare_part_id);
CREATE INDEX idx_industrial_alarms_state ON public.industrial_alarms (state, priority, triggered_at DESC);
CREATE INDEX idx_industrial_alarms_eq_metric ON public.industrial_alarms (equipment_id, metric_key, state);
CREATE INDEX idx_metrics_hourly_bucket ON public.equipment_metrics_hourly (equipment_id, bucket_hour DESC);
