






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Chain_SelectByID]

@chainId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM chains where chainId=@chainId

END

GO

