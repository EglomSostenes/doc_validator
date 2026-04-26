class AddStatusTransitionTriggerToValidationDocuments < ActiveRecord::Migration[7.1]
  def up
    execute <<-SQL
      CREATE OR REPLACE FUNCTION check_validation_document_status_transition()
      RETURNS TRIGGER AS $$
      BEGIN
        -- Se o status não mudou, permite a operação
        IF OLD.status = NEW.status THEN
          RETURN NEW;
        END IF;

        -- Só permite: pending (0) -> approved (1) OU pending (0) -> rejected (2)
        IF OLD.status = 0 AND (NEW.status = 1 OR NEW.status = 2) THEN
          RETURN NEW;
        END IF;

        -- Bloqueia qualquer outra mudança
        RAISE EXCEPTION 'Transição de status inválida de % para %', OLD.status, NEW.status;
      END;
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER trigger_check_status_transition
      BEFORE UPDATE ON validation_documents
      FOR EACH ROW
      EXECUTE FUNCTION check_validation_document_status_transition();
    SQL
  end

  def down
    execute <<-SQL
      DROP TRIGGER IF EXISTS trigger_check_status_transition ON validation_documents;
      DROP FUNCTION IF EXISTS check_validation_document_status_transition();
    SQL
  end
end
