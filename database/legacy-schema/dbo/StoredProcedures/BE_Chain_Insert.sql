






 CREATE PROCEDURE [dbo].[BE_Chain_Insert]
(
	@chainName nvarchar(255),
	@chainNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.chainId) from chains as C
	WHERE C.chainName = @chainName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.chainId) from chains as C
	WHERE C.chainNameEN = @chainNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
	INSERT INTO [chains] ([chainName], [chainNameEN], [isActive], [remarks]) VALUES (@chainName, @chainNameEN, @isActive, @remarks);
	
	SELECT chainId, chainName, chainNameEN, isActive, remarks FROM chains WHERE (chainId = SCOPE_IDENTITY())

GO

