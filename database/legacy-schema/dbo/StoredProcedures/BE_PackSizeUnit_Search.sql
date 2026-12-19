






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_PackSizeUnit_Search] 

@packTypeID bigint = -1,
@packUseID bigint = -1


AS
BEGIN
	SET NOCOUNT ON;
SELECT     distinct   packSizeUnits.sizeUnitId, packSizeUnits.sizeUnitName
FROM            packs INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId
						 WHERE
						 (@packTypeID =-1 OR packs.packTypeId= @packTypeID  )	
						 AND (@packUseID =-1 OR packs.packUseId=@packUseID)		
						 AND packs.isActive =1		
End

GO

