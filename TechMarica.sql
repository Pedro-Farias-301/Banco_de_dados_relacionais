DROP DATABASE IF EXISTS TechMarica;
CREATE DATABASE TechMarica 
USE TechMarica;


-- 1. CRIAÇÃO DAS TABELAS (DDL)


CREATE TABLE Funcionario (
    FuncionarioID   INT AUTO_INCREMENT PRIMARY KEY,
    Nome            VARCHAR(100) NOT NULL,
    Area            VARCHAR(50)  NOT NULL,
    Ativo           TINYINT(1)   NOT NULL DEFAULT 1,     
    DataAdmissao    DATE         DEFAULT (CURRENT_DATE)
);

CREATE TABLE Maquina (
    MaquinaID       INT AUTO_INCREMENT PRIMARY KEY,
    Codigo          VARCHAR(20)  NOT NULL UNIQUE,
    Descricao       VARCHAR(150) NOT NULL,
    DataAquisicao   DATE         DEFAULT (CURRENT_DATE)
);

CREATE TABLE Produto (
    ProdutoID           INT AUTO_INCREMENT PRIMARY KEY,
    CodigoInterno       VARCHAR(20)  NOT NULL UNIQUE,
    NomeComercial       VARCHAR(150) NOT NULL,
    ResponsavelTecnico  INT NOT NULL,
    CustoEstimado       DECIMAL(10,2) NOT NULL CHECK (CustoEstimado >= 0),
    DataCadastro        DATE NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT fk_resp_tecnico FOREIGN KEY (ResponsavelTecnico) 
        REFERENCES Funcionario(FuncionarioID)
);

CREATE TABLE OrdemProducao (
    OrdemID         INT AUTO_INCREMENT PRIMARY KEY,
    ProdutoID       INT NOT NULL,
    MaquinaID       INT NOT NULL,
    AutorizadorID   INT NOT NULL,
    DataInicio      DATE NOT NULL DEFAULT (CURRENT_DATE),
    DataConclusao   DATE NULL,
    Status          VARCHAR(20) NOT NULL DEFAULT 'EM PRODUÇÃO',
    CONSTRAINT fk_produto   FOREIGN KEY (ProdutoID)   REFERENCES Produto(ProdutoID),
    CONSTRAINT fk_maquina   FOREIGN KEY (MaquinaID)   REFERENCES Maquina(MaquinaID),
    CONSTRAINT fk_autorizador FOREIGN KEY (AutorizadorID) REFERENCES Funcionario(FuncionarioID)
);


-- 2. INSERÇÃO DE DADOS REALISTAS (DML)


INSERT INTO Funcionario (Nome, Area, Ativo) VALUES
('João Silva',        'Engenharia',   1),
('Maria Oliveira',    'Produção',     1),
('Carlos Mendes',     'Qualidade',    0),
('Ana Costa',         'Manutenção',   1),
('Roberto Lima',      'Engenharia',   1),
('Fernanda Souza',    'Produção',     0);

INSERT INTO Maquina (Codigo, Descricao) VALUES
('MAQ-01', 'Montadora Automática SMT'),
('MAQ-02', 'Forno de Refluxo por Convecção'),
('MAQ-03', 'Estação de Teste ICT'),
('MAQ-04', 'Impressora 3D de Protótipos');

INSERT INTO Produto (CodigoInterno, NomeComercial, ResponsavelTecnico, CustoEstimado, DataCadastro) VALUES
('SEN-100', 'Sensor de Temperatura IoT',          1, 142.90, '2022-04-15'),
('PCB-200', 'Placa Controladora ARM 32bits',      1, 318.00, '2023-01-20'),
('WIFI-300','Módulo WiFi + Bluetooth 5.0',        5, 189.90, '2023-08-10'),
('HUM-400', 'Sensor de Umidade Industrial',       2, 227.50, '2021-11-30'),
('PWR-500', 'Fonte Inteligente 12V 10A',          5, 412.30, '2024-02-28'),
('DIS-600', 'Display OLED Colorido 1.5"',         1,  98.70, '2024-05-12');

INSERT INTO OrdemProducao (ProdutoID, MaquinaID, AutorizadorID, DataInicio, DataConclusao, Status) VALUES
(1, 1, 1, '2025-11-10', NULL,           'EM PRODUÇÃO'),
(2, 2, 2, '2025-10-15', '2025-10-22',  'FINALIZADA'),
(3, 3, 1, '2025-11-18', NULL,           'EM PRODUÇÃO'),
(4, 1, 4, '2025-09-05', '2025-09-12',  'FINALIZADA'),
(5, 2, 2, '2025-11-20', NULL,           'EM PRODUÇÃO'),
(6, 4, 5, '2025-11-23', NULL,           'EM PRODUÇÃO');


-- 3. CONSULTAS AVANÇADAS (SELECT + JOINS + FUNÇÕES)


SELECT 
    o.OrdemID,
    p.NomeComercial      AS Produto,
    m.Descricao          AS Máquina,
    f.Nome               AS Autorizador,
    o.DataInicio,
    o.DataConclusao,
    o.Status
FROM OrdemProducao o
JOIN Produto   p ON o.ProdutoID   = p.ProdutoID
JOIN Maquina   m ON o.MaquinaID   = m.MaquinaID
JOIN Funcionario f ON o.AutorizadorID = f.FuncionarioID
ORDER BY o.DataInicio DESC;


SELECT * FROM Funcionario WHERE Ativo = 0;


SELECT 
    f.Nome AS `Responsável Técnico`,
    COUNT(*) AS `Total de Produtos`
FROM Produto p
JOIN Funcionario f ON p.ResponsavelTecnico = f.FuncionarioID
GROUP BY f.Nome
ORDER BY COUNT(*) DESC;


SELECT * FROM Produto WHERE NomeComercial LIKE 'Sensor%';


SELECT 
    NomeComercial,
    DataCadastro,
    TIMESTAMPDIFF(YEAR, DataCadastro, CURDATE()) AS `Idade (anos)`
FROM Produto;


SELECT 
    f.Area,
    ROUND(AVG(p.CustoEstimado), 2) AS `Custo Médio`
FROM Produto p
JOIN Funcionario f ON p.ResponsavelTecnico = f.FuncionarioID
GROUP BY f.Area;


-- 4. VIEW - Visão consolidada para o gerente


CREATE OR REPLACE VIEW vw_VisaoGeralProducao AS
SELECT 
    o.OrdemID,
    CONCAT(p.CodigoInterno, ' - ', p.NomeComercial) AS Produto,
    CONCAT(m.Codigo, ' - ', m.Descricao)            AS Máquina,
    aut.Nome                                        AS Autorizador,
    resp.Nome                                       AS `Responsável Técnico`,
    o.DataInicio,
    o.DataConclusao,
    o.Status,
    CONCAT('R$ ', FORMAT(p.CustoEstimado, 2))       AS `Custo Estimado`
FROM OrdemProducao o
JOIN Produto     p    ON o.ProdutoID     = p.ProdutoID
JOIN Maquina     m    ON o.MaquinaID     = m.MaquinaID
JOIN Funcionario aut  ON o.AutorizadorID = aut.FuncionarioID
JOIN Funcionario resp ON p.ResponsavelTecnico = resp.FuncionarioID;


SELECT * FROM vw_VisaoGeralProducao;


-- 5. STORED PROCEDURE - Criar nova ordem de produção


DELIMITER $$

CREATE PROCEDURE sp_NovaOrdemProducao(
    IN p_ProdutoID     INT,
    IN p_AutorizadorID INT,
    IN p_MaquinaID     INT,
    OUT p_Mensagem     VARCHAR(100)
)
BEGIN
  
    IF NOT EXISTS (SELECT 1 FROM Produto WHERE ProdutoID = p_ProdutoID) THEN
        SET p_Mensagem = 'ERRO: Produto não encontrado!';
    ELSEIF NOT EXISTS (SELECT 1 FROM Funcionario WHERE FuncionarioID = p_AutorizadorID AND Ativo = 1) THEN
        SET p_Mensagem = 'ERRO: Autorizador inválido ou inativo!';
    ELSEIF NOT EXISTS (SELECT 1 FROM Maquina WHERE MaquinaID = p_MaquinaID) THEN
        SET p_Mensagem = 'ERRO: Máquina não encontrada!';
    ELSE
        INSERT INTO OrdemProducao (ProdutoID, MaquinaID, AutorizadorID, DataInicio, Status)
        VALUES (p_ProdutoID, p_MaquinaID, p_AutorizadorID, CURDATE(), 'EM PRODUÇÃO');
        
        SET p_Mensagem = CONCAT('SUCESSO: Ordem criada com ID ', LAST_INSERT_ID(), '!');
    END IF;
END$$

DELIMITER ;


CALL sp_NovaOrdemProducao(3, 1, 2, @msg);
SELECT @msg;


-- 6. TRIGGER - Atualiza status automaticamente ao preencher DataConclusao


DELIMITER $$

CREATE TRIGGER trg_FinalizarOrdem
AFTER UPDATE ON OrdemProducao
FOR EACH ROW
BEGIN
    IF OLD.DataConclusao IS NULL AND NEW.DataConclusao IS NOT NULL THEN
        UPDATE OrdemProducao 
        SET Status = 'FINALIZADA'
        WHERE OrdemID = NEW.OrdemID;
    END IF;
END$$

DELIMITER ;



SELECT OrdemID, Status, DataConclusao FROM OrdemProducao WHERE OrdemID = 1;

UPDATE OrdemProducao 
SET DataConclusao = '2025-11-24' 
WHERE OrdemID = 1;


SELECT OrdemID, Status, DataConclusao FROM OrdemProducao WHERE OrdemID = 1;
