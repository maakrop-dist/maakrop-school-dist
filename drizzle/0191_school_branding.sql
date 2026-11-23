ALTER TABLE school ADD COLUMN default_color text;
ALTER TABLE school ADD COLUMN branding_version integer NOT NULL DEFAULT 1;
ALTER TABLE school ADD CONSTRAINT school_default_color_check CHECK
(default_color IS NULL OR default_color IN ('original','sky','mint','sprout','sunrise','peach','cheer','cloud','orange'));
CREATE FUNCTION app_school_branding_version() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF ROW(NEW.name, NEW.logo_s3_key, NEW.default_color, NEW.custom_domain)
IS DISTINCT FROM ROW(OLD.name, OLD.logo_s3_key, OLD.default_color, OLD.custom_domain) THEN
NEW.branding_version := OLD.branding_version + 1;
ELSE
NEW.branding_version := OLD.branding_version;
END IF;
RETURN NEW;
END $$;
CREATE TRIGGER school_branding_version BEFORE UPDATE ON school
FOR EACH ROW EXECUTE FUNCTION app_school_branding_version();
