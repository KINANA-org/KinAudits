






CREATE PROCEDURE [dbo].[BE_Brand_Delete]
(
	@Original_brandId bigint
)
AS
	SET NOCOUNT OFF;


--BEGIN TRY
DELETE FROM [brands] WHERE (([brandId] = @Original_brandId))
--END TRY
--BEGIN CATCH
--UPDATE [brands] SET isActive =0 WHERE (([brandId] = @Original_brandId))
--END CATCH; 

GO

