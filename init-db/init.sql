-- SDD: Tablo 1: agents
CREATE TABLE agents (
    agent_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    -- Token'ı ASLA düz metin olarak saklamayız. Hash'lenmiş halini saklarız.
    api_token_hash VARCHAR(256) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- SDD: Tablo 2: security_rules
CREATE TABLE security_rules (
    rule_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- Bu 'rule_name', C# kodumuzdaki IRule implementasyonunun adıyla eşleşecek.
    rule_name VARCHAR(255) NOT NULL UNIQUE, 
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT true,
    severity VARCHAR(20) NOT NULL DEFAULT 'Medium', -- 'Low', 'Medium', 'High'
    
    -- OCP (Açık/Kapalı Prensibi) için en kritik kolon!
    config_json JSONB
);

-- SDD: Tablo 3: alerts
CREATE TABLE alerts (
    alert_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    triggered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    
    triggered_rule_id UUID NOT NULL,
    agent_id UUID NOT NULL,
    
    severity VARCHAR(20) NOT NULL,
    description TEXT NOT NULL,
    
    -- Analiz için, uyarıyı tetikleyen ham olay verisini de saklayalım.
    triggering_event_data JSONB,
    
    is_acknowledged BOOLEAN NOT NULL DEFAULT false,
    
    -- İlişkisel bütünlüğü (Referential Integrity) sağlıyoruz.
    CONSTRAINT fk_rule
        FOREIGN KEY(triggered_rule_id) 
        REFERENCES security_rules(rule_id),
    CONSTRAINT fk_agent
        FOREIGN KEY(agent_id) 
        REFERENCES agents(agent_id)
);

-- Sorgu performansını artırmak için indeksler
CREATE INDEX idx_alerts_timestamp ON alerts (triggered_at DESC);
CREATE INDEX idx_alerts_rule_id ON alerts (triggered_rule_id);
CREATE INDEX idx_alerts_agent_id ON alerts (agent_id);

-- WBS 1.6 ve Test Planı için Başlangıç Verisi (Seed Data)

-- 1. Test Ajanı (TC-005: Auth Testi için)
-- Gerçekte 'test-token'in hash'ini (örn: SHA256) buraya koyarız.
-- Şimdilik kolaylık olması için 'test-token-hash' yazıyoruz.
INSERT INTO agents (name, api_token_hash) 
VALUES ('Test Agent 1', 'test-token-hash');

-- 2. Test Kuralları (TC-001: SQLi Testi ve OCP Testi için)
INSERT INTO security_rules (rule_name, description, severity, config_json)
VALUES 
('SqlInjectionRule', 'Basit SQL Enjeksiyonu kalıplarını ('' OR 1=1) algılar.', 'High', null),
('FailedLoginRule', 'Belirli bir zaman aralığında tekrarlanan başarısız giriş denemelerini algılar.', 'Medium', '{"threshold": 5, "window_minutes": 1}');